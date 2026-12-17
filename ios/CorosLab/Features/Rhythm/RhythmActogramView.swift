import CorosLabCore
import SwiftUI

/// `03 RHYTHM` — 21-Day Circadian Dot-Matrix Actogram with instant visual key,
/// realistic step-down coaching grounded in her current clock, tappable night rows,
/// and her three verified Kronauer Clock Laws.
public struct RhythmActogramView: View {
    @Bindable var store: AppStore

    @State private var selectedRowBioDate: String? = nil

    public init(store: AppStore) {
        self.store = store
    }

    public var body: some View {
        let rows = store.actogramDays
        let snap = store.currentSnapshot
        let coaching = PersonalResearchEngine.buildRhythmCoaching(rows: rows, snapshot: snap)
        let inspectedRow = selectedRowBioDate.flatMap { id in rows.first(where: { $0.bioDate == id }) }

        VStack(spacing: 0) {
            InstrumentHeaderBar(
                indexLabel: "03",
                title: "RHYTHM",
                trailingAccessory: AnyView(
                    Text("GOAL 12–8 AM")
                        .font(CorosFonts.microLabel)
                        .tracking(1.0)
                        .foregroundStyle(CorosColors.mutedLabel)
                )
            )

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    // Conditional amber hairline TRAVEL / POST-RETURN banner ONLY when active
                    if let snap, snap.isTravelAway || snap.isPostReturnWindow {
                        travelBanner(snapshot: snap)
                            .padding(.horizontal, 20)
                            .padding(.top, 10)
                    }

                    // 1. Smart, Realistic Top Coaching Readout (step-down aware)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(coaching.headline)
                            .font(.system(size: 15.5, weight: .semibold, design: .default))
                            .foregroundStyle(CorosColors.primaryText)
                            .lineSpacing(2)

                        Text(coaching.subheadline)
                            .font(CorosFonts.bodySecondary)
                            .foregroundStyle(CorosColors.secondaryText)
                            .lineSpacing(2.5)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 14)

                    // 2. Crystal-Clear Visual Key directly above the matrix
                    visualKeyBar(latestClock: coaching.latestClockLabel)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 10)

                    // 3. 21-Row Interactive Dot-Matrix Actogram Canvas
                    if !rows.isEmpty {
                        DotMatrixActogramCanvas(
                            rows: rows,
                            selectedBioDate: selectedRowBioDate,
                            onSelectRow: { bioDate in
                                CorosHaptics.selection()
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    selectedRowBioDate = (selectedRowBioDate == bioDate) ? nil : bioDate
                                }
                            }
                        )
                        .padding(.horizontal, 20)
                        .padding(.bottom, 10)

                        // Inline tooltip when any night row is tapped (zero tutorial clutter when unselected)
                        if let row = inspectedRow {
                            nightTooltipStrip(row: row)
                                .padding(.horizontal, 20)
                                .padding(.bottom, 12)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    } else {
                        Text("No actogram days loaded.")
                            .font(CorosFonts.bodySecondary)
                            .foregroundStyle(CorosColors.mutedLabel)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 40)
                    }

                    HairlineDivider()
                        .padding(.horizontal, 20)
                        .padding(.bottom, 14)

                    // 4. Inline "Your Three Clock Laws" Reality Strip
                    clockLawsSection(laws: coaching.clockLaws)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 16)

                    HairlineDivider()
                        .padding(.horizontal, 20)
                        .padding(.bottom, 14)

                    // 5. 3-LED Daily Protocol Strip
                    protocolStrip(coaching: coaching)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 18)

                    // 6. Late REM · 7D AVG proportional balance bar
                    lateRemBalanceBar(coaching: coaching)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 28)
                }
            }
        }
        .background(CorosColors.background)
    }

    // MARK: - Crystal-Clear Visual Key Above Matrix

    private func visualKeyBar(latestClock: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 12) {
                keyDot(color: CorosColors.deepBlue, label: "Deep")
                keyDot(color: CorosColors.amber, label: "Early REM")
                keyDot(color: CorosColors.mint, label: "Late REM")
                HStack(spacing: 4) {
                    Circle()
                        .stroke(CorosColors.primaryText, lineWidth: 1.25)
                        .frame(width: 6.5, height: 6.5)
                    Text("Bay Swim")
                        .font(.system(size: 10.0, weight: .regular, design: .default))
                        .foregroundStyle(CorosColors.secondaryText)
                }
                Spacer()
            }
            HStack(spacing: 14) {
                HStack(spacing: 5) {
                    Capsule()
                        .fill(CorosColors.mint)
                        .frame(width: 13, height: 2.2)
                        .shadow(color: CorosColors.mint.opacity(0.6), radius: 3)
                    Text("Body Clock (\(latestClock))")
                        .font(.system(size: 10.5, weight: .medium, design: .default))
                        .foregroundStyle(CorosColors.mint)
                }

                HStack(spacing: 5) {
                    Capsule()
                        .fill(Color(hex: 0x94B0CC).opacity(0.75))
                        .frame(width: 13, height: 1.4)
                    Text("Wake-Up Time")
                        .font(.system(size: 10.5, weight: .regular, design: .default))
                        .foregroundStyle(Color(hex: 0x94B0CC))
                }
                Spacer()
            }
        }
    }

    private func keyDot(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6.5, height: 6.5)
            Text(label)
                .font(.system(size: 10.5, weight: .regular, design: .default))
                .foregroundStyle(CorosColors.secondaryText)
        }
    }

    // MARK: - Tapped Night Inline Tooltip

    private func nightTooltipStrip(row: ActogramDayRow) -> some View {
        let onsetTxt = row.sleepOnsetLocalHr.finiteOrNil.map { WatchClock.format12HourClock($0) } ?? "--"
        let offsetTxt = row.sleepOffsetLocalHr.finiteOrNil.map { WatchClock.format12HourClock($0) } ?? "--"
        let deepTxt = row.deepMin.finiteOrNil.map { String(format: "%.0fm Deep", $0) } ?? "--"
        let remTxt = row.lateC3C5RemMin.finiteOrNil.map { String(format: "%.0fm late REM", $0) } ?? "--"
        let hasSwim = !row.morningBaySwims.isEmpty

        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(CorosFormat.shortMonthDay(row.bioDate))
                    .font(CorosFonts.microLabel)
                    .foregroundStyle(CorosColors.primaryText)
                Text("·")
                    .foregroundStyle(CorosColors.mutedLabel)
                Text(row.hasMainSleep ? "\(onsetTxt) → \(offsetTxt)" : "Watch not worn")
                    .font(CorosFonts.microLabel)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.secondaryText)
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selectedRowBioDate = nil
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(CorosColors.mutedLabel)
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 12) {
                Text(deepTxt)
                    .font(CorosFonts.microAxis)
                    .foregroundStyle(CorosColors.deepBlue)
                Text(remTxt)
                    .font(CorosFonts.microAxis)
                    .foregroundStyle((row.lateC3C5RemMin ?? 0) < 25 ? CorosColors.amber : CorosColors.mint)
                if hasSwim {
                    Text("○ MORNING BAY SWIM · -25M PULL")
                        .font(.system(size: 9.0, weight: .medium, design: .monospaced))
                        .foregroundStyle(CorosColors.bayCyan)
                }
            }
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(hex: 0x0C0F14))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(CorosColors.mint.opacity(0.32), lineWidth: 0.7))
        )
    }

    // MARK: - Inline "Your Three Clock Laws" (Kronauer Verified)

    private func clockLawsSection(laws: [RhythmClockLaw]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("YOUR THREE CLOCK LAWS")
                .font(CorosFonts.microAxis)
                .tracking(1.3)
                .foregroundStyle(CorosColors.primaryText)

            ForEach(laws) { law in
                let accent = CorosColors.accent(for: law.tone)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(law.headline)
                            .font(.system(size: 10.0, weight: .semibold, design: .monospaced))
                            .tracking(0.9)
                            .foregroundStyle(CorosColors.primaryText)

                        Text(law.statPill)
                            .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                            .tracking(0.7)
                            .foregroundStyle(accent)
                            .padding(.horizontal, 6.5)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(accent.opacity(0.14)))

                        Spacer()
                    }

                    Text(law.body)
                        .font(CorosFonts.bodySecondary)
                        .foregroundStyle(CorosColors.secondaryText)
                        .lineSpacing(1.8)
                }
            }
        }
    }

    private func travelBanner(snapshot: DailyStateSnapshot) -> some View {
        let label: String
        if snapshot.isTravelAway {
            label = "TRAVEL AWAY · CLOCK SHIFT PAUSED UNTIL RETURN TO SF"
        } else {
            let dayText = snapshot.daysSinceReturn.map { "DAY +\($0)" } ?? "ACTIVE"
            label = "WESTWARD RETURN · \(dayText) · 7-DAY JET-LAG PROTECTION"
        }

        return HStack(spacing: 8) {
            Circle()
                .fill(CorosColors.amber)
                .frame(width: 5.5, height: 5.5)
            Text(label)
                .font(CorosFonts.microAxis)
                .tracking(0.9)
                .foregroundStyle(CorosColors.amber)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Spacer()
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 10)
        .overlay(
            Rectangle()
                .stroke(CorosColors.amber.opacity(0.45), lineWidth: 0.6)
        )
    }

    private func protocolStrip(coaching: RhythmCoachingBrief) -> some View {
        HStack(alignment: .top, spacing: 10) {
            protocolItem(
                activeColor: coaching.dimLightOnTrack ? CorosColors.mint : CorosColors.amber,
                headline: coaching.isStepDownNeeded ? "STEP -45M" : "10:00 PM",
                sublabel: "DIM SCREENS"
            )
            Spacer()
            protocolItem(
                activeColor: coaching.morningLightOnTrack ? CorosColors.mint : CorosColors.amber,
                headline: "WAKE + 15M",
                sublabel: "OUTDOOR SUN"
            )
            Spacer()
            protocolItem(
                activeColor: coaching.weekendCapOnTrack ? CorosColors.mint : CorosColors.amber,
                headline: "WEEKEND",
                sublabel: "CAP ≤45M"
            )
        }
    }

    private func protocolItem(activeColor: Color, headline: String, sublabel: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Circle()
                    .fill(activeColor)
                    .frame(width: 6, height: 6)
                Text(headline)
                    .font(CorosFonts.headerTitle)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.primaryText)
            }
            Text(sublabel)
                .font(CorosFonts.microAxis)
                .tracking(0.9)
                .foregroundStyle(CorosColors.mutedLabel)
        }
    }

    private func lateRemBalanceBar(coaching: RhythmCoachingBrief) -> some View {
        let deepFrac = CGFloat(min(0.95, max(0.05, coaching.deepSharePct / 100.0)))
        let remFrac = 1.0 - deepFrac

        return VStack(alignment: .leading, spacing: 7) {
            Text(String(format: "LATE-NIGHT REM · 7-DAY AVG %.0f MIN", coaching.rem7dAvgMin))
                .font(CorosFonts.microAxis)
                .tracking(1.1)
                .foregroundStyle(CorosColors.primaryText.opacity(0.9))

            GeometryReader { geo in
                let w = geo.size.width
                let h: CGFloat = 6.0
                let gap: CGFloat = 2.0
                HStack(spacing: gap) {
                    RoundedRectangle(cornerRadius: 2.0)
                        .fill(CorosColors.deepBlue)
                        .frame(width: max(4, w * deepFrac - gap * 0.5), height: h)
                    RoundedRectangle(cornerRadius: 2.0)
                        .fill(CorosColors.mint)
                        .frame(width: max(4, w * remFrac - gap * 0.5), height: h)
                }
            }
            .frame(height: 6)

            HStack {
                Text(String(format: "DEEP %.0f%%", coaching.deepSharePct))
                    .font(CorosFonts.microAxis)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.mutedLabel)
                Spacer()
                Text(String(format: "REM %.0f%%", coaching.remSharePct))
                    .font(CorosFonts.microAxis)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.mutedLabel)
            }
        }
    }
}

// MARK: - 21-Row Interactive Dot-Matrix Actogram Canvas (`8 PM -> 12 PM`)

private struct DotMatrixActogramCanvas: View {
    let rows: [ActogramDayRow]
    let selectedBioDate: String?
    let onSelectRow: (String) -> Void

    private let startHr: Double = 20.0
    private let endHr: Double = 36.0 // 12:00 PM next day
    private let binCount: Int = 32   // 30-min bins

    var body: some View {
        let rowHeight: CGFloat = 18.0
        let axisHeaderHeight: CGFloat = 24.0
        let axisFooterHeight: CGFloat = 22.0
        let totalHeight = axisHeaderHeight + CGFloat(rows.count) * rowHeight + axisFooterHeight

        Canvas { context, size in
            let w = size.width
            guard w > 120, !rows.isEmpty else { return }

            let dateColW: CGFloat = 46.0
            let gridX0 = dateColW + 6.0
            let gridW = max(60.0, w - gridX0)
            let colStep = gridW / CGFloat(binCount)
            let dotR = min(3.4, max(2.2, colStep * 0.34))

            let mapHrToX: (Double) -> CGFloat = { hr in
                let norm = min(1.0, max(0.0, (hr - startHr) / (endHr - startHr)))
                return gridX0 + CGFloat(norm) * gridW
            }

            // 1. Clean 12-hour top time axis labels (`8 PM`, `12 AM`, `4 AM`, `8 AM`, `12 PM`)
            let axisHours: [(hr: Double, label: String)] = [
                (20.0, "8 PM"),
                (24.0, "12 AM"),
                (28.0, "4 AM"),
                (32.0, "8 AM"),
                (36.0, "12 PM"),
            ]
            for tick in axisHours {
                let tx = mapHrToX(tick.hr)
                let anchor: UnitPoint = tick.hr == 20.0 ? .leading : (tick.hr == 36.0 ? .trailing : .center)
                context.draw(
                    Text(tick.label)
                        .font(CorosFonts.microAxis)
                        .monospacedDigit()
                        .foregroundStyle(CorosColors.mutedLabel),
                    at: CGPoint(x: tx, y: 7),
                    anchor: anchor
                )
            }
            for step in 0...16 {
                let tx = mapHrToX(startHr + Double(step))
                var tPath = Path()
                tPath.move(to: CGPoint(x: tx, y: 15))
                tPath.addLine(to: CGPoint(x: tx, y: (step % 4 == 0) ? 20 : 18))
                context.stroke(tPath, with: .color(Color(hex: 0x303540)), lineWidth: 0.6)
            }

            // 2. Vertical dashed 10 PM CLOCK GOAL line
            let targetX = mapHrToX(22.0)
            let gridTop = axisHeaderHeight
            let gridBottom = axisHeaderHeight + CGFloat(rows.count) * rowHeight
            var targetLine = Path()
            targetLine.move(to: CGPoint(x: targetX, y: gridTop - 2))
            targetLine.addLine(to: CGPoint(x: targetX, y: gridBottom + 4))
            context.stroke(
                targetLine,
                with: .color(CorosColors.mutedLabel.opacity(0.45)),
                style: StrokeStyle(lineWidth: 0.75, dash: [2.5, 2.5])
            )
            context.draw(
                Text("10 PM CLOCK GOAL")
                    .font(CorosFonts.microAxis)
                    .foregroundStyle(CorosColors.mutedLabel),
                at: CGPoint(x: max(gridX0 + 48, targetX), y: gridBottom + 14),
                anchor: .center
            )

            // 3. Draw 21 rows of 30-min stage dots + Bay swim hollow rings
            var pdlmoPoints: [CGPoint] = []
            var wakePoints: [CGPoint] = []

            for (rowIdx, row) in rows.enumerated() {
                let cy = gridTop + (CGFloat(rowIdx) + 0.5) * rowHeight
                let isSelected = (row.bioDate == selectedBioDate)

                if isSelected {
                    let rowBg = CGRect(x: 0, y: cy - rowHeight * 0.48, width: w, height: rowHeight * 0.96)
                    context.fill(Path(roundedRect: rowBg, cornerRadius: 3), with: .color(CorosColors.mint.opacity(0.10)))
                }

                context.draw(
                    Text(CorosFormat.shortMonthDay(row.bioDate))
                        .font(.system(size: 8.5, weight: isSelected ? .semibold : .regular, design: .monospaced))
                        .foregroundStyle(isSelected ? CorosColors.primaryText : CorosColors.mutedLabel),
                    at: CGPoint(x: 0, y: cy),
                    anchor: .leading
                )

                let binColors = classifyBins(for: row)
                for col in 0..<binCount {
                    let cx = gridX0 + (CGFloat(col) + 0.5) * colStep
                    let rect = CGRect(x: cx - dotR, y: cy - dotR, width: dotR * 2, height: dotR * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(binColors[col]))
                }

                // Morning SF Bay swim hollow white rings
                for swim in row.morningBaySwims {
                    let rawHr = swim.localStartHr.finiteOrNil ?? 8.0
                    let unwrapped = rawHr < 18.0 ? rawHr + 24.0 : rawHr
                    guard unwrapped >= startHr && unwrapped <= endHr else { continue }
                    let sx = mapHrToX(unwrapped)
                    let ringR = dotR + 0.9
                    let ringRect = CGRect(x: sx - ringR, y: cy - ringR, width: ringR * 2, height: ringR * 2)
                    context.fill(Path(ellipseIn: ringRect), with: .color(CorosColors.background))
                    context.stroke(Path(ellipseIn: ringRect), with: .color(CorosColors.primaryText), lineWidth: 1.25)
                }

                if let pHr = row.pdlmoHr.finiteOrNil {
                    let unwrapped = pHr < 16.0 ? pHr + 24.0 : pHr
                    let px = mapHrToX(min(endHr, max(startHr, unwrapped)))
                    pdlmoPoints.append(CGPoint(x: px, y: cy))
                }

                if row.hasMainSleep, let wHr = row.sleepOffsetLocalHr.finiteOrNil {
                    let unwrapped = wHr < 18.0 ? wHr + 24.0 : wHr
                    let wx = mapHrToX(min(endHr, max(startHr, unwrapped)))
                    wakePoints.append(CGPoint(x: wx, y: cy))
                }
            }

            // 4. Secondary, subtler Wake-Up Time spline (cool silver-blue, thinner than Body Clock)
            if wakePoints.count >= 2 {
                let wakeColor = Color(hex: 0x94B0CC)
                let wakeSpline = smoothPath(points: wakePoints)
                context.stroke(
                    wakeSpline,
                    with: .color(wakeColor.opacity(0.68)),
                    style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round)
                )
                if let lastWake = wakePoints.last {
                    let wr: CGFloat = 2.5
                    context.fill(
                        Path(ellipseIn: CGRect(x: lastWake.x - wr, y: lastWake.y - wr, width: wr * 2, height: wr * 2)),
                        with: .color(wakeColor.opacity(0.85))
                    )
                }
            }

            // 5. Primary glowing mint Biological Sleep Clock spline (unobstructed)
            if pdlmoPoints.count >= 2 {
                let spline = smoothPath(points: pdlmoPoints)
                context.drawLayer { layer in
                    layer.addFilter(.blur(radius: 4))
                    layer.stroke(spline, with: .color(CorosColors.mint.opacity(0.65)), lineWidth: 3.4)
                }
                context.stroke(
                    spline,
                    with: .color(CorosColors.mint),
                    style: StrokeStyle(lineWidth: 1.85, lineCap: .round, lineJoin: .round)
                )

                if let last = pdlmoPoints.last {
                    let dotR: CGFloat = 3.6
                    context.fill(
                        Path(ellipseIn: CGRect(x: last.x - dotR, y: last.y - dotR, width: dotR * 2, height: dotR * 2)),
                        with: .color(CorosColors.mint)
                    )
                }
            }
        }
        .frame(height: totalHeight)
        .contentShape(Rectangle())
        .gesture(
            SpatialTapGesture()
                .onEnded { value in
                    let y = value.location.y - axisHeaderHeight
                    let idx = Int(floor(y / rowHeight))
                    if idx >= 0 && idx < rows.count {
                        onSelectRow(rows[idx].bioDate)
                    }
                }
        )
    }

    private func classifyBins(for row: ActogramDayRow) -> [Color] {
        var colors = [Color](repeating: Color(hex: 0x16181C), count: binCount)
        guard row.hasMainSleep else { return colors }

        let staged = row.sleepBlocks.filter(\.isStagedBlock)
        if let dayNum = Self.parseIsoDayNumber(row.bioDate), !staged.isEmpty {
            let baseLocalEpoch = Int64(dayNum - 1) * 86400 - Int64(row.tzOffsetMin) * 60
            let isShortRem = (row.lateC3C5RemMin.finiteOrNil ?? 30.0) < 25.0

            for col in 0..<binCount {
                let binStartSec = baseLocalEpoch + Int64((startHr + Double(col) * 0.5) * 3600.0)
                let binEndSec = binStartSec + 1800

                var deepSec: Int64 = 0
                var remSec: Int64 = 0
                var lightSec: Int64 = 0

                for blk in staged {
                    let ov = min(blk.endUtcEpoch, binEndSec) - max(blk.startUtcEpoch, binStartSec)
                    guard ov > 0 else { continue }
                    switch blk.stage {
                    case .deep: deepSec += ov
                    case .rem: remSec += ov
                    case .light: lightSec += ov
                    case .awake, .inBed, .asleepUnspecified: break
                    }
                }

                let totalAsleep = deepSec + remSec + lightSec
                guard totalAsleep >= 300 else { continue }

                if remSec >= deepSec && remSec >= lightSec {
                    colors[col] = (isShortRem || col < 18) ? CorosColors.amber : CorosColors.mint
                } else if deepSec >= lightSec || col < 16 {
                    colors[col] = CorosColors.deepBlue
                } else {
                    colors[col] = Color(hex: 0x3A4452)
                }
            }
            return colors
        }

        if let onset = row.sleepOnsetLocalHr.finiteOrNil, let offset = row.sleepOffsetLocalHr.finiteOrNil, offset > onset {
            let mid = onset + (offset - onset) * 0.55
            for col in 0..<binCount {
                let binMid = startHr + (Double(col) + 0.5) * 0.5
                if binMid >= onset && binMid <= offset {
                    colors[col] = binMid < mid ? CorosColors.deepBlue : CorosColors.mint.opacity(0.75)
                }
            }
        }
        return colors
    }

    private func smoothPath(points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        guard points.count > 2 else {
            for pt in points.dropFirst() { path.addLine(to: pt) }
            return path
        }
        for i in 1..<(points.count - 1) {
            let mid = CGPoint(
                x: (points[i].x + points[i + 1].x) * 0.5,
                y: (points[i].y + points[i + 1].y) * 0.5
            )
            path.addQuadCurve(to: mid, control: points[i])
        }
        if let last = points.last {
            path.addLine(to: last)
        }
        return path
    }

    private static func parseIsoDayNumber(_ isoDate: String) -> Int? {
        let parts = isoDate.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var comps = DateComponents()
        comps.year = parts[0]; comps.month = parts[1]; comps.day = parts[2]
        guard let date = cal.date(from: comps) else { return nil }
        return Int(floor(date.timeIntervalSince1970 / 86400.0))
    }
}
