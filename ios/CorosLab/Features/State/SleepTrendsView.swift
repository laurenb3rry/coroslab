import CorosLabCore
import SwiftUI

/// `01 STATE · TRENDS` — Personal Sleep Research & Longitudinal Lab mined strictly
/// from real SQLite archive rows: 8 real crashes timeline, Mon–Sun biological signature,
/// endurance athlete sleep fingerprint, and 30D / 90D / ALL progress trackers.
public struct SleepTrendsView: View {
    public enum ProgressWindow: String, CaseIterable {
        case d30 = "30D"
        case d90 = "90D"
        case all = "ALL"
    }

    @Bindable var store: AppStore

    @State private var selectedCrashId: String? = nil
    @State private var selectedWeekday: Int = 0 // 0 = MON (her strongest recovery peak!)
    @State private var progressWindow: ProgressWindow = .d90

    public init(store: AppStore) {
        self.store = store
    }

    public var body: some View {
        let crashes = PersonalResearchEngine.mineCrashEpisodes(from: store.allNightRows)
        let weekly = PersonalResearchEngine.mineWeeklySignature(from: store.allNightRows)
        let fingerprint = PersonalResearchEngine.mineEnduranceFingerprint(
            from: store.allNightRows,
            workouts: store.workouts
        )
        let defaultCrashId = PersonalProfileStore.current.defaultSelectedCrashId
        let activeCrash = crashes.first(where: { $0.id == selectedCrashId })
            ?? (defaultCrashId.flatMap { defId in crashes.first(where: { $0.id == defId }) })
            ?? crashes.last
        let progress = ProgressTrackerSnapshot.compute(
            from: store.allNightRows,
            upTo: store.selectedBioDate,
            window: progressWindow
        )

        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                // 1. REAL CRASHES TIMELINE
                crashTimelineSection(crashes: crashes, activeCrash: activeCrash)

                HairlineDivider().padding(.horizontal, 20)

                // 2. YOUR WEEKLY BIOLOGICAL SIGNATURE (Mon–Sun)
                weeklySignatureSection(days: weekly)

                HairlineDivider().padding(.horizontal, 20)

                // 3. YOUR ENDURANCE ATHLETE SLEEP FINGERPRINT
                enduranceFingerprintSection(items: fingerprint)

                HairlineDivider().padding(.horizontal, 20)

                // 4. LIVE PROGRESS TRACKERS (30D / 90D / ALL)
                progressTrackersSection(model: progress)
            }
            .padding(.bottom, 36)
        }
        .background(CorosColors.background)
    }

    // MARK: - 1. Real Crashes Archive Timeline

    private func crashTimelineSection(crashes: [CrashEpisodeDetail], activeCrash: CrashEpisodeDetail?) -> some View {
        let travelCount = crashes.filter(\.isTravelTriggered).count
        let homeCount = crashes.count - travelCount

        let spanLabel = PersonalProfileStore.current.archiveSpanLabel
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("YOUR \(crashes.count) REAL CRASHES · \(spanLabel)")
                    .font(CorosFonts.microAxis)
                    .tracking(1.3)
                    .foregroundStyle(CorosColors.primaryText)
                Spacer()
                Text("\(travelCount) TRAVEL · \(homeCount) HOME")
                    .font(CorosFonts.microAxis)
                    .tracking(0.9)
                    .foregroundStyle(CorosColors.mutedLabel)
            }

            // Full archive timeline Canvas with 50 bpm line + shaded crash episodes
            ArchiveCrashTimelineCanvas(
                nights: store.allNightRows,
                crashes: crashes,
                selectedCrashId: activeCrash?.id
            )
            .frame(height: 128)

            // Horizontal scrollable crash episode chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(crashes) { ep in
                        let isSelected = (ep.id == activeCrash?.id)
                        let chipColor = ep.isTravelTriggered ? CorosColors.coral : CorosColors.amber

                        Button {
                            CorosHaptics.selection()
                            withAnimation(.easeInOut(duration: 0.22)) {
                                selectedCrashId = ep.id
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(chipColor)
                                    .frame(width: 5.5, height: 5.5)
                                Text(ep.title.uppercased())
                                    .font(.system(size: 9.5, weight: isSelected ? .semibold : .regular, design: .monospaced))
                                    .tracking(0.8)
                                    .foregroundStyle(isSelected ? CorosColors.primaryText : CorosColors.secondaryText)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(isSelected ? chipColor.opacity(0.18) : Color(hex: 0x0C0E12))
                                    .overlay(
                                        Capsule().stroke(
                                            isSelected ? chipColor.opacity(0.75) : CorosColors.hairline,
                                            lineWidth: isSelected ? 0.9 : 0.5
                                        )
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Selected crash dossier (clean boxless hairline readout)
            if let ep = activeCrash {
                let toneColor = ep.isTravelTriggered ? CorosColors.coral : CorosColors.amber
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(ep.title)
                            .font(.system(size: 15, weight: .semibold, design: .default))
                            .foregroundStyle(CorosColors.primaryText)

                        Text(ep.isTravelTriggered ? "WESTWARD TRAVEL" : "HOME STRAIN")
                            .font(.system(size: 8.5, weight: .medium, design: .monospaced))
                            .tracking(0.8)
                            .foregroundStyle(toneColor)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(
                                Capsule().fill(toneColor.opacity(0.14))
                            )

                        Spacer()

                        Text("\(CorosFormat.shortMonthDay(ep.startDate)) · \(ep.durationDays)D")
                            .font(CorosFonts.microAxis)
                            .monospacedDigit()
                            .foregroundStyle(CorosColors.mutedLabel)
                    }

                    HStack(spacing: 16) {
                        miniStat(
                            label: "PEAK FLOOR",
                            value: ep.peakFloorBpm.map { String(format: "%.1f bpm", $0) } ?? "--",
                            color: CorosColors.coral
                        )
                        miniStat(
                            label: "LOWEST HRV",
                            value: ep.minHrvMs.map { String(format: "%.0f ms", $0) } ?? "--",
                            color: CorosColors.amber
                        )
                        miniStat(
                            label: "EARLY SIGN",
                            value: ep.hrvLockLeadMs.map { String(format: "%.1f ms freeze", $0) }
                                ?? (ep.coolingLeadSlope.map { String(format: "%+.1f/hr", $0) } ?? "Flight home"),
                            color: CorosColors.mint
                        )
                    }

                    Text(ep.storyLine)
                        .font(CorosFonts.bodySecondary)
                        .foregroundStyle(CorosColors.secondaryText)
                        .lineSpacing(2.4)
                }
                .padding(.top, 6)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 22)
    }

    // MARK: - 2. Your Weekly Biological Signature (Mon–Sun)

    private func weeklySignatureSection(days: [WeeklySignatureDay]) -> some View {
        let activeDay = days.first(where: { $0.weekdayIndex == selectedWeekday }) ?? days.first

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("YOUR WEEKLY PATTERN")
                    .font(CorosFonts.microAxis)
                    .tracking(1.3)
                    .foregroundStyle(CorosColors.primaryText)
                Spacer()
                Text("MON PEAK · SUN WIRED")
                    .font(CorosFonts.microAxis)
                    .tracking(0.8)
                    .foregroundStyle(CorosColors.mutedLabel)
            }

            // Interactive 7-day OLED bar profile (HRV height + Floor readout + signature badge)
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(days) { day in
                    let isSelected = (day.weekdayIndex == activeDay?.weekdayIndex)
                    let hrv = day.avgHrvMs ?? 90.0
                    let normH = min(1.0, max(0.24, (hrv - 84.0) / 18.0))
                    let barColor: Color = {
                        switch day.weekdayIndex {
                        case 0: return CorosColors.mint
                        case 1, 2, 3: return CorosColors.amber
                        case 6: return CorosColors.coral
                        default: return CorosColors.bayCyan
                        }
                    }()

                    Button {
                        CorosHaptics.selection()
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedWeekday = day.weekdayIndex
                        }
                    } label: {
                        VStack(spacing: 5) {
                            Text(day.avgHrvMs.map { String(format: "%.0f", $0) } ?? "--")
                                .font(.system(size: 10.0, weight: isSelected ? .semibold : .regular, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(isSelected ? barColor : CorosColors.mutedLabel)

                            ZStack(alignment: .bottom) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(Color(hex: 0x12151A))
                                    .frame(height: 68)

                                RoundedRectangle(cornerRadius: 3)
                                    .fill(
                                        LinearGradient(
                                            colors: [barColor.opacity(isSelected ? 0.95 : 0.45), barColor.opacity(isSelected ? 0.40 : 0.16)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(height: max(16, CGFloat(normH) * 68.0))
                                    .shadow(color: isSelected ? barColor.opacity(0.45) : .clear, radius: 6)
                            }
                            .frame(maxWidth: .infinity)

                            Text(day.shortLabel)
                                .font(.system(size: 9.5, weight: isSelected ? .semibold : .regular, design: .monospaced))
                                .tracking(0.8)
                                .foregroundStyle(isSelected ? CorosColors.primaryText : CorosColors.mutedLabel)
                        }
                        .padding(.vertical, 4)
                        .overlay(alignment: .bottom) {
                            if isSelected {
                                Rectangle()
                                    .fill(barColor)
                                    .frame(height: 1.5)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 4)

            if let day = activeDay {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Text("\(day.shortLabel) MORNINGS")
                            .font(CorosFonts.microLabel)
                            .tracking(1.1)
                            .foregroundStyle(CorosColors.primaryText)

                        if let badge = day.badge {
                            let badgeColor: Color = (day.weekdayIndex == 0) ? CorosColors.mint : (day.weekdayIndex == 6 ? CorosColors.coral : CorosColors.amber)
                            Text(badge)
                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                .tracking(0.8)
                                .foregroundStyle(badgeColor)
                                .padding(.horizontal, 6.5)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(badgeColor.opacity(0.14)))
                        }

                        Spacer()

                        Text("\(day.sampleCount) NIGHTS")
                            .font(CorosFonts.microAxis)
                            .foregroundStyle(CorosColors.mutedLabel)
                    }

                    HStack(spacing: 14) {
                        miniStat(label: "FLOOR", value: day.avgFloorBpm.map { String(format: "%.1f", $0) } ?? "--", color: (day.avgFloorBpm ?? 50) < 49 ? CorosColors.mint : CorosColors.primaryText)
                        miniStat(label: "HRV", value: day.avgHrvMs.map { String(format: "%.0f ms", $0) } ?? "--", color: CorosColors.mint)
                        miniStat(label: "ASLEEP", value: CorosFormat.durationHM(day.avgAsleepMin), color: CorosColors.primaryText)
                        miniStat(label: "LATE REM", value: day.avgLateRemMin.map { String(format: "%.0fm", $0) } ?? "--", color: (day.avgLateRemMin ?? 0) < 25 ? CorosColors.amber : CorosColors.mint)
                    }

                    Text(day.insight)
                        .font(CorosFonts.bodySecondary)
                        .foregroundStyle(CorosColors.secondaryText)
                        .lineSpacing(2.4)
                }
                .padding(.top, 6)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 22)
    }

    // MARK: - 3. Endurance Athlete Sleep Fingerprint

    private func enduranceFingerprintSection(items: [EnduranceFingerprintItem]) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("WHAT MAKES YOUR BODY UNIQUE")
                    .font(CorosFonts.microAxis)
                    .tracking(1.3)
                    .foregroundStyle(CorosColors.primaryText)
                Spacer()
                Text("YOU VS TYPICAL")
                    .font(CorosFonts.microAxis)
                    .foregroundStyle(CorosColors.mutedLabel)
            }

            ForEach(items) { item in
                let accent = CorosColors.accent(for: item.tone)
                VStack(alignment: .leading, spacing: 7) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(item.title)
                            .font(.system(size: 10.0, weight: .medium, design: .monospaced))
                            .tracking(0.9)
                            .foregroundStyle(CorosColors.secondaryText)
                        Spacer()
                        Text(item.yourValue)
                            .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(accent)
                        Text("vs \(item.typicalNorm)")
                            .font(.system(size: 10.0, weight: .regular, design: .monospaced))
                            .foregroundStyle(CorosColors.mutedLabel)
                    }

                    // Dual horizontal comparison bar
                    GeometryReader { geo in
                        let w = geo.size.width
                        VStack(alignment: .leading, spacing: 3) {
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(hex: 0x171A20)).frame(height: 4.5)
                                Capsule().fill(accent).frame(width: max(8, w * CGFloat(item.yourFillFraction)), height: 4.5)
                            }
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(hex: 0x111317)).frame(height: 2.5)
                                Capsule().fill(CorosColors.mutedLabel.opacity(0.45)).frame(width: max(8, w * CGFloat(item.normFillFraction)), height: 2.5)
                            }
                        }
                    }
                    .frame(height: 10)

                    Text(item.explanation)
                        .font(CorosFonts.bodySecondary)
                        .foregroundStyle(CorosColors.secondaryText)
                        .lineSpacing(2.3)
                }
                .padding(.bottom, 4)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 22)
    }

    // MARK: - 4. Live Progress Trackers (30D · 90D · ALL)

    private func progressTrackersSection(model: ProgressTrackerSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("LIVE PROGRESS TRACKERS")
                    .font(CorosFonts.microAxis)
                    .tracking(1.3)
                    .foregroundStyle(CorosColors.primaryText)

                Spacer()

                HStack(spacing: 6) {
                    ForEach(ProgressWindow.allCases, id: \.self) { win in
                        let selected = (win == progressWindow)
                        Button {
                            CorosHaptics.selection()
                            withAnimation(.easeInOut(duration: 0.2)) {
                                progressWindow = win
                            }
                        } label: {
                            Text(win.rawValue)
                                .font(.system(size: 9.5, weight: selected ? .semibold : .regular, design: .monospaced))
                                .tracking(0.8)
                                .foregroundStyle(selected ? CorosColors.primaryText : CorosColors.mutedLabel)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(selected ? CorosColors.mint.opacity(0.16) : Color.clear)
                                        .overlay(
                                            Capsule().stroke(
                                                selected ? CorosColors.mint.opacity(0.55) : CorosColors.hairline,
                                                lineWidth: 0.6
                                            )
                                        )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 22)
            .padding(.bottom, 12)

            // Tracker 1: Bedtime Shift toward 12:00 AM–8:00 AM
            VStack(alignment: .leading, spacing: 8) {
                Text("BEDTIME SHIFT TOWARD 12–8 AM")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.mutedLabel)

                Text("\(model.earlierOnsetClock) → \(model.recentOnsetClock)")
                    .font(CorosFonts.largeNumber)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.primaryText)

                ScrubbableGlowSparkline(
                    points: model.onsetPoints,
                    referenceValue: 24.0,
                    referenceLabel: "12:00 AM GOAL",
                    formatValue: { WatchClock.format12HourClock($0) }
                )
                .frame(height: 64)

                Text(model.onsetCaption)
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)

            HairlineDivider().padding(.horizontal, 20)

            // Tracker 2: Peak Rested Mornings
            VStack(alignment: .leading, spacing: 8) {
                Text("PEAK RESTED MORNINGS")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.mutedLabel)

                Text(String(format: "%.0f%% → %.0f%% of nights", model.earlierWellRestedPct, model.recentWellRestedPct))
                    .font(CorosFonts.largeNumber)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.primaryText)

                let p = PersonalProfileStore.current
                ScrubbableGlowSparkline(
                    points: model.wellRestedPoints,
                    referenceValue: p.peakRestedCalmPct,
                    referenceLabel: String(format: "%.0f%% CALM+7.5H RATE", p.peakRestedCalmPct),
                    formatValue: { String(format: "%.0f%%", $0) }
                )
                .frame(height: 64)

                Text(model.wellRestedCaption)
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)

            HairlineDivider().padding(.horizontal, 20)

            // Tracker 3: Midweek Late REM Recovery
            VStack(alignment: .leading, spacing: 8) {
                Text("MIDWEEK LATE REM RECOVERY")
                    .font(CorosFonts.microAxis)
                    .tracking(1.2)
                    .foregroundStyle(CorosColors.mutedLabel)

                Text(String(format: "%.0f min → %.0f min", model.earlierMidweekRemMin, model.recentMidweekRemMin))
                    .font(CorosFonts.largeNumber)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.primaryText)

                MidweekRemPillBarsCanvas(values: model.midweekRemSeriesMin)
                    .frame(height: 64)

                Text("Hours 6–8 bring back the late dream sleep that midweek alarms clip by \(PersonalProfileStore.current.shortNightRemCutPct)%.")
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
    }

    private func miniStat(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 8.5, weight: .regular, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(CorosColors.mutedLabel)
            Text(value)
                .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Archive Crash Timeline Canvas

private struct ArchiveCrashTimelineCanvas: View {
    let nights: [DailyNightRow]
    let crashes: [CrashEpisodeDetail]
    let selectedCrashId: String?

    var body: some View {
        let sorted = nights.sorted { $0.bioDate < $1.bioDate }
        let total = max(1, sorted.count)
        let dateIndex = Dictionary(uniqueKeysWithValues: sorted.enumerated().map { ($0.element.bioDate, $0.offset) })

        VStack(spacing: 4) {
            Canvas { context, size in
                let w = size.width
                let h = size.height
                guard w > 20, h > 20, sorted.count >= 2 else { return }

                let padTop: CGFloat = 14
                let padBottom: CGFloat = 14
                let plotH = h - padTop - padBottom

                let mapX: (Int) -> CGFloat = { idx in
                    CGFloat(idx) / CGFloat(max(1, total - 1)) * w
                }
                let hrLo = 43.0
                let hrHi = 59.0
                let mapY: (Double) -> CGFloat = { bpm in
                    let norm = min(1.0, max(0.0, (bpm - hrLo) / (hrHi - hrLo)))
                    return padTop + plotH * CGFloat(1.0 - norm)
                }

                // 1. Shade all 8 real crash troughs
                for ep in crashes {
                    guard let sIdx = dateIndex[ep.startDate], let eIdx = dateIndex[ep.endDate] else { continue }
                    let x0 = mapX(sIdx)
                    let x1 = max(x0 + 4.0, mapX(eIdx))
                    let isSel = (ep.id == selectedCrashId)
                    let baseColor = ep.isTravelTriggered ? CorosColors.coral : CorosColors.amber
                    let band = CGRect(x: x0, y: 0, width: x1 - x0, height: h)
                    context.fill(Path(band), with: .color(baseColor.opacity(isSel ? 0.30 : 0.13)))
                    if isSel {
                        var topBar = Path()
                        topBar.move(to: CGPoint(x: x0, y: 1))
                        topBar.addLine(to: CGPoint(x: x1, y: 1))
                        context.stroke(topBar, with: .color(baseColor), lineWidth: 2.0)
                    }
                }

                // 2. 50 BPM personal line (anchored cleanly on LEFT with dark backdrop pill so spikes never collide!)
                let y50 = mapY(50.0)
                var line50 = Path()
                line50.move(to: CGPoint(x: 0, y: y50))
                line50.addLine(to: CGPoint(x: w, y: y50))
                context.stroke(
                    line50,
                    with: .color(CorosColors.mint.opacity(0.42)),
                    style: StrokeStyle(lineWidth: 0.75, dash: [3, 3])
                )
                let labelY50 = max(9, y50 - 9)
                context.fill(
                    Path(roundedRect: CGRect(x: 0, y: labelY50 - 7, width: 46, height: 14), cornerRadius: 3),
                    with: .color(Color.black.opacity(0.82))
                )
                context.draw(
                    Text("50 BPM")
                        .font(CorosFonts.microAxis)
                        .foregroundStyle(CorosColors.mint.opacity(0.88)),
                    at: CGPoint(x: 3, y: labelY50),
                    anchor: .leading
                )

                // 3. 7-day rolling sleeping floor HR curve (mint <50, coral >=50)
                var pts: [(x: CGFloat, y: CGFloat, bpm: Double)] = []
                for idx in sorted.indices {
                    let lo = max(0, idx - 3)
                    let hi = min(sorted.count - 1, idx + 3)
                    let vals = sorted[lo...hi].compactMap { $0.nnHrBpm.finiteOrNil }
                    guard !vals.isEmpty else { continue }
                    let avg = vals.reduce(0, +) / Double(vals.count)
                    pts.append((mapX(idx), mapY(avg), avg))
                }

                guard pts.count >= 2 else { return }
                for i in 1..<pts.count {
                    var seg = Path()
                    seg.move(to: CGPoint(x: pts[i - 1].x, y: pts[i - 1].y))
                    seg.addLine(to: CGPoint(x: pts[i].x, y: pts[i].y))
                    let segColor = pts[i].bpm >= 50.0 ? CorosColors.coral : CorosColors.mint
                    context.stroke(seg, with: .color(segColor.opacity(0.90)), lineWidth: 1.45)
                }
            }

            // Start / Mid / End month labels
            HStack {
                if let first = sorted.first {
                    Text(shortMonthYear(first.bioDate))
                }
                Spacer()
                if sorted.count > 2 {
                    Text(shortMonthYear(sorted[sorted.count / 2].bioDate))
                }
                Spacer()
                if let last = sorted.last {
                    Text(shortMonthYear(last.bioDate))
                }
            }
            .font(CorosFonts.microAxis)
            .foregroundStyle(CorosColors.mutedLabel)
        }
    }

    private func shortMonthYear(_ iso: String) -> String {
        let p = iso.split(separator: "-")
        guard p.count == 3, let m = Int(p[1]), m >= 1, m <= 12 else { return iso }
        let months = ["JAN","FEB","MAR","APR","MAY","JUN","JUL","AUG","SEP","OCT","NOV","DEC"]
        return "\(months[m - 1]) '\(p[0].suffix(2))"
    }
}

// MARK: - Progress Tracker Data Aggregator (30D / 90D / ALL)

private struct ProgressTrackerSnapshot {
    let earlierOnsetClock: String
    let recentOnsetClock: String
    let onsetPoints: [(label: String, value: Double)]
    let onsetCaption: String
    let earlierWellRestedPct: Double
    let recentWellRestedPct: Double
    let wellRestedPoints: [(label: String, value: Double)]
    let wellRestedCaption: String
    let earlierMidweekRemMin: Double
    let recentMidweekRemMin: Double
    let midweekRemSeriesMin: [Double]

    static func compute(
        from allNights: [DailyNightRow],
        upTo bioDate: String,
        window: SleepTrendsView.ProgressWindow
    ) -> ProgressTrackerSnapshot {
        let eligible = allNights.filter { $0.hasMainSleep && (bioDate.isEmpty || $0.bioDate <= bioDate) }
        let slice: [DailyNightRow]
        let bucketCount: Int
        switch window {
        case .d30:
            slice = Array(eligible.suffix(30))
            bucketCount = 8
        case .d90:
            slice = Array(eligible.suffix(90))
            bucketCount = 10
        case .all:
            slice = eligible
            bucketCount = 14
        }

        let half = max(1, slice.count / 2)
        let firstHalf = Array(slice.prefix(half))
        let secondHalf = Array(slice.suffix(max(1, slice.count - half)))

        let earlierOnset = median(firstHalf.compactMap { $0.sleepOnsetLocalHr.finiteOrNil }) ?? 25.8
        let recentOnset = median(secondHalf.compactMap { $0.sleepOnsetLocalHr.finiteOrNil }) ?? earlierOnset
        let shiftEarlierMin = (earlierOnset - recentOnset) * 60.0

        let p = PersonalProfileStore.current
        let onsetPts = bucketLabeledMeans(from: slice, bucketCount: bucketCount) { $0.sleepOnsetLocalHr.finiteOrNil }
        let onsetCaption: String
        if shiftEarlierMin >= 5.0 {
            onsetCaption = String(format: "%.0f min closer to midnight across this %@ window. Dim lights after 10 PM so the shift holds.", shiftEarlierMin, window.rawValue)
        } else if shiftEarlierMin <= -5.0 {
            onsetCaption = String(format: "Bedtime drifted %.0f min later across %@. Dim evening screens first — bright late light cancels %d%% of morning sun.", abs(shiftEarlierMin), window.rawValue, p.eveningLightCancelPct)
        } else {
            onsetCaption = "Bedtime held steady within 5 min across \(window.rawValue). Pair 10 PM dim lights with morning Bay swims to pull toward midnight."
        }

        let isPeakRested: (DailyNightRow) -> Bool = { r in
            guard let nn = r.nnHrBpm.finiteOrNil else { return false }
            let remOk = (r.lateC3C5RemMin.finiteOrNil ?? r.remMin.finiteOrNil ?? 0.0) >= 40.0
            let nadirOk = (r.lemursNadirBinPct.finiteOrNil ?? 60.0) <= 75.0
            let seesawOk = (r.hrHrvAntiphaseR.finiteOrNil ?? -0.25) >= -0.50
            let stressOk = (r.onsetStress60mMean.finiteOrNil ?? 28.0) < 35.0
            return nn < 50.0 && remOk && nadirOk && seesawOk && stressOk
        }

        let earlierWell = pct(firstHalf, matching: isPeakRested)
        let recentWell = pct(secondHalf, matching: isPeakRested)
        let wellPts = bucketLabeledPercentages(from: slice, bucketCount: bucketCount, matching: isPeakRested)
        let wellCaption = String(format: "Baseline is %.0f%% across your year — jumping %.1f× to %.0f%% whenever you hit 7.5h+ asleep under 30 bedtime stress.", p.peakRestedBasePct, p.peakRestedMultiplier, p.peakRestedCalmPct)

        let midweek = slice.filter { isMidweek($0.bioDate) }
        let midweekBuckets = bucketLabeledMeans(from: midweek.isEmpty ? slice : midweek, bucketCount: min(12, max(2, midweek.count))) {
            $0.lateC3C5RemMin.finiteOrNil ?? $0.remMin.finiteOrNil
        }
        let remValues = midweekBuckets.map(\.value)

        return ProgressTrackerSnapshot(
            earlierOnsetClock: WatchClock.format12HourClock(earlierOnset),
            recentOnsetClock: WatchClock.format12HourClock(recentOnset),
            onsetPoints: onsetPts.isEmpty ? [("START", earlierOnset), ("NOW", recentOnset)] : onsetPts,
            onsetCaption: onsetCaption,
            earlierWellRestedPct: earlierWell,
            recentWellRestedPct: recentWell,
            wellRestedPoints: wellPts.isEmpty ? [("START", earlierWell), ("NOW", recentWell)] : wellPts,
            wellRestedCaption: wellCaption,
            earlierMidweekRemMin: remValues.first ?? 14.0,
            recentMidweekRemMin: remValues.last ?? 20.0,
            midweekRemSeriesMin: remValues.isEmpty ? [14.0, 20.0] : remValues
        )
    }

    private static func median(_ values: [Double]) -> Double? {
        let s = values.filter(\.isFinite).sorted()
        guard !s.isEmpty else { return nil }
        let m = s.count / 2
        return s.count % 2 == 1 ? s[m] : 0.5 * (s[m - 1] + s[m])
    }

    private static func pct(_ rows: [DailyNightRow], matching predicate: (DailyNightRow) -> Bool) -> Double {
        guard !rows.isEmpty else { return 0.0 }
        return 100.0 * Double(rows.filter(predicate).count) / Double(rows.count)
    }

    private static func bucketLabeledMeans(
        from rows: [DailyNightRow],
        bucketCount: Int,
        extract: (DailyNightRow) -> Double?
    ) -> [(label: String, value: Double)] {
        guard !rows.isEmpty else { return [] }
        let k = min(bucketCount, rows.count)
        var out: [(String, Double)] = []
        for i in 0..<k {
            let lo = (i * rows.count) / k
            let hi = max(lo + 1, ((i + 1) * rows.count) / k)
            let sub = Array(rows[lo..<min(hi, rows.count)])
            let vals = sub.compactMap(extract)
            let lbl = sub.last.map { CorosFormat.shortMonthDay($0.bioDate) } ?? ""
            if !vals.isEmpty {
                out.append((lbl, vals.reduce(0, +) / Double(vals.count)))
            } else if let prev = out.last {
                out.append((lbl, prev.1))
            }
        }
        return out
    }

    private static func bucketLabeledPercentages(
        from rows: [DailyNightRow],
        bucketCount: Int,
        matching predicate: (DailyNightRow) -> Bool
    ) -> [(label: String, value: Double)] {
        guard !rows.isEmpty else { return [] }
        let k = min(bucketCount, rows.count)
        var out: [(String, Double)] = []
        for i in 0..<k {
            let lo = (i * rows.count) / k
            let hi = max(lo + 1, ((i + 1) * rows.count) / k)
            let sub = Array(rows[lo..<min(hi, rows.count)])
            let lbl = sub.last.map { CorosFormat.shortMonthDay($0.bioDate) } ?? ""
            out.append((lbl, pct(sub, matching: predicate)))
        }
        return out
    }

    private static func isMidweek(_ isoDate: String) -> Bool {
        let parts = isoDate.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return false }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var comps = DateComponents()
        comps.year = parts[0]; comps.month = parts[1]; comps.day = parts[2]
        guard let dt = cal.date(from: comps) else { return false }
        let wd = cal.component(.weekday, from: dt)
        return wd >= 2 && wd <= 5
    }
}

// MARK: - Scrubbable Glowing Mint Sparkline

private struct ScrubbableGlowSparkline: View {
    let points: [(label: String, value: Double)]
    let referenceValue: Double?
    let referenceLabel: String?
    let formatValue: (Double) -> String

    @State private var scrubIdx: Int? = nil

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    let finiteVals = points.map(\.value).filter(\.isFinite)
                    guard finiteVals.count >= 2, size.width > 20, size.height > 20 else { return }

                    let padTop: CGFloat = 10
                    let padBottom: CGFloat = 10
                    let plotH = size.height - padTop - padBottom

                    var lo = finiteVals.min() ?? 0.0
                    var hi = finiteVals.max() ?? 1.0
                    if let ref = referenceValue.finiteOrNil {
                        lo = min(lo, ref - 0.3)
                        hi = max(hi, ref + 0.3)
                    }
                    if abs(hi - lo) < 1e-4 { lo -= 1; hi += 1 }
                    let span = hi - lo

                    let mapY: (Double) -> CGFloat = { v in
                        let norm = min(1.0, max(0.0, (v - lo) / span))
                        return padTop + plotH * CGFloat(1.0 - norm)
                    }

                    if let ref = referenceValue.finiteOrNil {
                        let ry = mapY(ref)
                        var refPath = Path()
                        refPath.move(to: CGPoint(x: 0, y: ry))
                        refPath.addLine(to: CGPoint(x: size.width, y: ry))
                        context.stroke(
                            refPath,
                            with: .color(CorosColors.mutedLabel.opacity(0.5)),
                            style: StrokeStyle(lineWidth: 0.75, dash: [3, 3])
                        )
                        if let label = referenceLabel {
                            context.draw(
                                Text(label)
                                    .font(CorosFonts.microAxis)
                                    .foregroundStyle(CorosColors.mutedLabel),
                                at: CGPoint(x: size.width - 2, y: max(8, ry - 9)),
                                anchor: .trailing
                            )
                        }
                    }

                    let usableW = max(10, size.width - 6)
                    let pts: [CGPoint] = points.enumerated().map { idx, item in
                        let x = CGFloat(idx) / CGFloat(max(1, points.count - 1)) * usableW
                        return CGPoint(x: x, y: mapY(item.value))
                    }

                    var linePath = Path()
                    linePath.move(to: pts[0])
                    for i in 1..<pts.count { linePath.addLine(to: pts[i]) }

                    var fillPath = linePath
                    if let last = pts.last {
                        fillPath.addLine(to: CGPoint(x: last.x, y: size.height))
                        fillPath.addLine(to: CGPoint(x: pts[0].x, y: size.height))
                        fillPath.closeSubpath()
                        context.fill(
                            fillPath,
                            with: .linearGradient(
                                Gradient(colors: [CorosColors.mint.opacity(0.22), CorosColors.mint.opacity(0.02), .clear]),
                                startPoint: CGPoint(x: 0, y: padTop),
                                endPoint: CGPoint(x: 0, y: size.height)
                            )
                        )
                    }

                    context.drawLayer { layer in
                        layer.addFilter(.blur(radius: 4))
                        layer.stroke(linePath, with: .color(CorosColors.mint.opacity(0.5)), lineWidth: 3.0)
                    }
                    context.stroke(
                        linePath,
                        with: .color(CorosColors.mint),
                        style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
                    )

                    let activePt = scrubIdx.flatMap { $0 < pts.count ? pts[$0] : nil } ?? pts.last
                    if let pt = activePt {
                        if scrubIdx != nil {
                            var hair = Path()
                            hair.move(to: CGPoint(x: pt.x, y: 0))
                            hair.addLine(to: CGPoint(x: pt.x, y: size.height))
                            context.stroke(hair, with: .color(CorosColors.primaryText.opacity(0.45)), lineWidth: 0.75)
                        }
                        let dotR: CGFloat = 3.8
                        context.fill(
                            Path(ellipseIn: CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2)),
                            with: .color(CorosColors.mint)
                        )
                    }
                }

                if let idx = scrubIdx, idx < points.count {
                    let item = points[idx]
                    Text("\(item.label) · \(formatValue(item.value))")
                        .font(CorosFonts.microAxis)
                        .monospacedDigit()
                        .foregroundStyle(CorosColors.primaryText)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(Color(hex: 0x0D0F14))
                                .overlay(Capsule().stroke(CorosColors.hairline, lineWidth: 0.6))
                        )
                        .padding(.top, 2)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard points.count >= 2 else { return }
                        let f = min(1.0, max(0.0, value.location.x / max(1, geo.size.width)))
                        let idx = Int((f * Double(points.count - 1)).rounded())
                        if idx != scrubIdx {
                            scrubIdx = idx
                            CorosHaptics.selection()
                        }
                    }
                    .onEnded { _ in scrubIdx = nil }
            )
        }
    }
}

// MARK: - Midweek REM Amber-to-Mint Pill Bars

private struct MidweekRemPillBarsCanvas: View {
    let values: [Double]

    var body: some View {
        Canvas { context, size in
            let finiteVals = values.compactMap(\.finiteOrNil)
            guard !finiteVals.isEmpty, size.width > 20, size.height > 20 else { return }

            let maxVal = max(45.0, finiteVals.max() ?? 45.0)
            let n = finiteVals.count
            let slotW = size.width / CGFloat(n)
            let barW = min(9.5, max(5.0, slotW * 0.34))
            let padTop: CGFloat = 8
            let maxBarH = size.height - padTop - 4

            for (i, val) in finiteVals.enumerated() {
                let norm = min(1.0, max(0.08, val / maxVal))
                let barH = max(10.0, CGFloat(norm) * maxBarH)
                let x = CGFloat(i) * slotW + (slotW - barW) * 0.5
                let y = size.height - 4 - barH
                let rect = CGRect(x: x, y: y, width: barW, height: barH)
                let pill = Path(roundedRect: rect, cornerRadius: barW * 0.5)

                let isHealthy = val >= 22.0
                let topColor = isHealthy ? CorosColors.mint : CorosColors.amber
                let bottomColor = CorosColors.amber

                context.drawLayer { layer in
                    layer.addFilter(.blur(radius: 5))
                    layer.fill(pill, with: .color(topColor.opacity(isHealthy ? 0.35 : 0.22)))
                }

                context.fill(
                    pill,
                    with: .linearGradient(
                        Gradient(colors: [topColor, bottomColor]),
                        startPoint: CGPoint(x: x, y: y),
                        endPoint: CGPoint(x: x, y: y + barH)
                    )
                )
            }
        }
    }
}
