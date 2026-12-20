import CorosLabCore
import SwiftUI

/// `01 STATE · TODAY` vertical canvas preserving the clean OLED above-the-fold layout
/// with tactile press-and-hold spatial morphs on the orb, perimeter drivers, and 2×2 metrics,
/// scrolling seamlessly into `SleepBreakdownSection`.
public struct StateTodayView: View {
    @Bindable var store: AppStore

    @State private var expandedMetricId: String? = nil
    @State private var pressingMetricId: String? = nil

    public init(store: AppStore) {
        self.store = store
    }

    public var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                if let snap = store.currentSnapshot {
                    VStack(spacing: 0) {
                        // 1. Plain-English morning verdict directly on pure #000000
                        Text(snap.verdictLine)
                            .font(CorosFonts.bodyNarrative)
                            .foregroundStyle(CorosColors.primaryText.opacity(0.92))
                            .lineSpacing(2.5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 20)
                            .padding(.top, 8)
                            .padding(.bottom, 4)
                            .id("state_top")

                        // 2. Interactive 2D Equilibrium Field Dial + Press-and-Hold Spatial Morphs
                        EquilibriumFieldView(
                            snapshot: snap,
                            trail7Days: store.trail7Days,
                            latestBioDate: store.latestWornBioDate,
                            initialExpandedLens: store.initialExpandLens,
                            onSelectBioDate: { bioDate in
                                store.selectBioDate(bioDate)
                            }
                        )
                        .padding(.bottom, 6)

                        // 3. Strictly boxless, strictly center-aligned 2x2 metrics (hold any to inspect)
                        metricsGrid(snapshot: snap)
                            .padding(.horizontal, 20)
                            .padding(.bottom, 14)

                        // 4. Edge-to-edge horizontal proportional sleep-stage bar
                        sleepStageBar(snapshot: snap)
                            .padding(.horizontal, 20)
                            .padding(.bottom, 18)

                        // 5. Below-the-fold Sleep Breakdown + Inter-Expert Council (Sleep Expert + Personal Twin)
                        SleepBreakdownSection(
                            snapshot: snap,
                            intraday: store.selectedIntraday,
                            sleepExpertReport: store.currentSleepExpertReport,
                            isSyncing: store.isSyncing,
                            onSyncHealth: {
                                Task { await store.syncHealthKitNow() }
                            }
                        )
                        .id("sleep_breakdown")
                    }
                } else {
                    Text("No sleep record loaded.")
                        .font(CorosFonts.bodySecondary)
                        .foregroundStyle(CorosColors.mutedLabel)
                        .padding(.top, 80)
                }
            }
            .background(CorosColors.background)
            .onAppear {
                if store.shouldScrollToBreakdown && store.currentSnapshot != nil {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        proxy.scrollTo("sleep_breakdown", anchor: .top)
                        store.shouldScrollToBreakdown = false
                    }
                }
            }
            .onChange(of: store.currentSnapshot?.bioDate) { _, newBio in
                expandedMetricId = nil
                if newBio != nil && store.shouldScrollToBreakdown {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        proxy.scrollTo("sleep_breakdown", anchor: .top)
                        store.shouldScrollToBreakdown = false
                    }
                }
            }
            .onChange(of: store.shouldScrollToBreakdown) { _, shouldScroll in
                if shouldScroll && store.currentSnapshot != nil {
                    withAnimation(.easeInOut(duration: 0.35)) {
                        proxy.scrollTo("sleep_breakdown", anchor: .top)
                    }
                    store.shouldScrollToBreakdown = false
                }
            }
        }
    }

    // MARK: - Boxless Strictly Center-Aligned 2x2 Metrics + Press-and-Hold Focal Discovery

    private func metricsGrid(snapshot: DailyStateSnapshot) -> some View {
        let asleepStr = CorosFormat.durationHM(snapshot.asleepMin)

        // Solve the `LATE REM: 0m` vs big orange REM bars contradiction:
        // Show Total REM alongside Late REM (Cycles 3–5) clearly so the hero metric ALWAYS matches the hypnogram!
        let totalRem = snapshot.remMin.finiteOrNil
        let lateRem = snapshot.lateC3C5RemMin.finiteOrNil
        let primaryRem = totalRem ?? lateRem
        let remStr = primaryRem.map { String(format: "%.0fm", $0) } ?? "--"
        let lateIsCut = (lateRem ?? 0.0) < 25.0
        let remSubDelta: String? = {
            if let l = lateRem {
                return String(format: "%.0fm late", l)
            }
            return nil
        }()
        let remValueColor: Color = {
            if let t = totalRem, t >= 15 { return CorosColors.primaryText }
            if lateIsCut { return CorosColors.amber }
            return CorosColors.primaryText
        }()
        let remDeltaColor: Color = lateIsCut ? CorosColors.amber : CorosColors.mint

        let floorBpm = snapshot.nnHrBpm.finiteOrNil
        let floorStr = floorBpm.map { String(format: "%.1f", $0) } ?? "--"
        let floorDotColor: Color? = {
            guard let bpm = floorBpm else { return nil }
            if bpm < 50.0 { return CorosColors.mint }
            if bpm < 53.0 { return CorosColors.amber }
            return CorosColors.coral
        }()

        let hrvStr = snapshot.hrvMeanMs.finiteOrNil.map { String(format: "%.0f", $0) } ?? "--"
        let hrvUnit: String? = snapshot.hrvMeanMs.finiteOrNil != nil ? "ms" : nil

        return VStack(spacing: 18) {
            HStack(alignment: .top, spacing: 12) {
                interactiveMetric(id: "asleep") {
                    CenteredMetricCell(
                        valueText: asleepStr,
                        label: "ASLEEP"
                    )
                }
                interactiveMetric(id: "late_rem") {
                    CenteredMetricCell(
                        valueText: remStr,
                        unitOrDelta: remSubDelta,
                        valueColor: remValueColor,
                        deltaColor: remDeltaColor,
                        label: "REM SLEEP"
                    )
                }
            }

            if expandedMetricId == "asleep" || expandedMetricId == "late_rem", let id = expandedMetricId {
                metricFocalLens(content: PersonalResearchEngine.metricLens(metricId: id, snapshot: snapshot))
                    .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
            }

            HStack(alignment: .top, spacing: 12) {
                interactiveMetric(id: "floor_bpm") {
                    CenteredMetricCell(
                        valueText: floorStr,
                        indicatorDotColor: floorDotColor,
                        label: "FLOOR BPM (<50)"
                    )
                }
                interactiveMetric(id: "overnight_hrv") {
                    CenteredMetricCell(
                        valueText: hrvStr,
                        unitOrDelta: hrvUnit,
                        valueColor: CorosColors.primaryText,
                        deltaColor: CorosColors.primaryText,
                        label: "OVERNIGHT HRV"
                    )
                }
            }

            if expandedMetricId == "floor_bpm" || expandedMetricId == "overnight_hrv", let id = expandedMetricId {
                metricFocalLens(content: PersonalResearchEngine.metricLens(metricId: id, snapshot: snapshot))
                    .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
            }
        }
    }

    private func interactiveMetric<Content: View>(id: String, @ViewBuilder content: () -> Content) -> some View {
        let isPressing = (pressingMetricId == id)
        let isExpanded = (expandedMetricId == id)

        return content()
            .padding(.vertical, 4)
            .overlay(alignment: .bottom) {
                if isExpanded {
                    Rectangle()
                        .fill(CorosColors.mint.opacity(0.65))
                        .frame(width: 36, height: 1.0)
                }
            }
            .scaleEffect(isPressing ? 0.95 : 1.0)
            .animation(.easeOut(duration: 0.16), value: isPressing)
            .contentShape(Rectangle())
            .onTapGesture {
                CorosHaptics.light()
                withAnimation(.spring(response: 0.34, dampingFraction: 0.85)) {
                    expandedMetricId = (expandedMetricId == id) ? nil : id
                }
            }
            .onLongPressGesture(
                minimumDuration: 0.26,
                maximumDistance: 18,
                pressing: { pressing in
                    if pressing {
                        pressingMetricId = id
                        CorosHaptics.soft()
                    } else if pressingMetricId == id {
                        pressingMetricId = nil
                    }
                },
                perform: {
                    pressingMetricId = nil
                    CorosHaptics.medium()
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.85)) {
                        expandedMetricId = (expandedMetricId == id) ? nil : id
                    }
                }
            )
    }

    private func metricFocalLens(content: SpatialLensContent) -> some View {
        let accent = CorosColors.accent(for: content.tone)
        return VStack(alignment: .leading, spacing: 8) {
            Rectangle().fill(accent.opacity(0.45)).frame(height: 0.7)

            HStack {
                Text(content.eyebrow)
                    .font(CorosFonts.microAxis)
                    .tracking(1.1)
                    .foregroundStyle(accent)
                Spacer()
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(CorosColors.mutedLabel)
            }

            Text(content.headline)
                .font(.system(size: 15, weight: .semibold, design: .default))
                .foregroundStyle(CorosColors.primaryText)

            HStack(spacing: 12) {
                ForEach(content.contrastPoints) { pt in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(pt.label)
                            .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                            .tracking(0.8)
                            .foregroundStyle(CorosColors.mutedLabel)
                        Text(pt.value)
                            .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(CorosColors.accent(for: pt.tone))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            Text(content.researchNote)
                .font(CorosFonts.bodySecondary)
                .foregroundStyle(CorosColors.secondaryText)
                .lineSpacing(2)

            Text(content.tonightMove)
                .font(.system(size: 12.5, weight: .medium, design: .default))
                .foregroundStyle(CorosColors.primaryText.opacity(0.92))
                .lineSpacing(1.5)

            Rectangle().fill(CorosColors.hairline).frame(height: 0.6)
        }
        .padding(.vertical, 6)
        .background(accent.opacity(0.04))
        .contentShape(Rectangle())
        .onTapGesture {
            CorosHaptics.light()
            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                expandedMetricId = nil
            }
        }
    }

    // MARK: - Horizontal Sleep-Stage Proportional Bar

    private func sleepStageBar(snapshot: DailyStateSnapshot) -> some View {
        let deep = max(0.0, snapshot.deepMin.finiteOrNil ?? 0.0)
        let light = max(0.0, snapshot.lightMin.finiteOrNil ?? 0.0)
        let rem = max(0.0, snapshot.remMin.finiteOrNil ?? 0.0)
        let lateRem = snapshot.lateC3C5RemMin.finiteOrNil
        let missingRem = max(0.0, lateRem.map { 49.0 - $0 } ?? 0.0)
        let total = max(1.0, deep + light + rem + missingRem)

        let deepFrac = CGFloat(deep / total)
        let lightFrac = CGFloat(light / total)
        let remFrac = CGFloat(rem / total)
        let missFrac = CGFloat(missingRem / total)
        let showMissing = missingRem >= 5.0

        return VStack(spacing: 7) {
            GeometryReader { geo in
                let w = geo.size.width
                let h: CGFloat = 6.5
                let gap: CGFloat = 2.0

                let deepW = max(0, w * deepFrac - gap)
                let lightW = max(0, w * lightFrac - gap)
                let remW = max(0, w * remFrac - (showMissing ? gap : 0))
                let missW = showMissing ? max(0, w * missFrac) : 0

                HStack(spacing: gap) {
                    if deepW > 1 {
                        RoundedRectangle(cornerRadius: 2.0)
                            .fill(CorosColors.deepBlue)
                            .frame(width: deepW, height: h)
                    }
                    if lightW > 1 {
                        RoundedRectangle(cornerRadius: 2.0)
                            .fill(CorosColors.lightSlate)
                            .frame(width: lightW, height: h)
                    }
                    if remW > 1 {
                        if showMissing {
                            HStack(spacing: 1.5) {
                                RoundedRectangle(cornerRadius: 2.0)
                                    .fill(CorosColors.mint)
                                    .frame(width: remW * 0.62, height: h)
                                RoundedRectangle(cornerRadius: 2.0)
                                    .fill(CorosColors.amber)
                                    .frame(width: max(2, remW * 0.38 - 1.5), height: h)
                            }
                        } else {
                            RoundedRectangle(cornerRadius: 2.0)
                                .fill(CorosColors.mint)
                                .frame(width: remW, height: h)
                        }
                    }
                    if showMissing && missW > 4 {
                        RoundedRectangle(cornerRadius: 2.0)
                            .strokeBorder(
                                CorosColors.mutedLabel.opacity(0.65),
                                style: StrokeStyle(lineWidth: 0.9, dash: [3, 2.5])
                            )
                            .frame(width: missW, height: h)
                    }
                }
            }
            .frame(height: 7)

            HStack {
                Text("DEEP")
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(CorosColors.mutedLabel)
                Spacer()
                Text("LIGHT")
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(CorosColors.mutedLabel)
                Spacer()
                Text("REM")
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(CorosColors.mutedLabel)
                if showMissing {
                    Spacer()
                    Text("LATE REM CUT")
                        .font(CorosFonts.microAxis)
                        .tracking(0.8)
                        .foregroundStyle(CorosColors.amber.opacity(0.85))
                }
            }
        }
    }
}
