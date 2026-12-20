import CorosLabCore
import SwiftUI

/// Scrolled-down Sleep Breakdown section with scrubbable hypnogram, safe HR-missing Seesaw
/// fallback + 1-tap `SYNC HEALTH`, finger-drag scrubbing, press-and-hold Seesaw discovery lens,
/// and plain-English captions beneath Bedtime & Tonight gauges.
public struct SleepBreakdownSection: View {
    public let snapshot: DailyStateSnapshot
    public let intraday: NightIntradayBundle?
    public let sleepExpertReport: SleepExpertReport?
    public let isSyncing: Bool
    public let onSyncHealth: () -> Void

    @State private var showSeesawLens: Bool = false

    public init(
        snapshot: DailyStateSnapshot,
        intraday: NightIntradayBundle?,
        sleepExpertReport: SleepExpertReport? = nil,
        isSyncing: Bool = false,
        onSyncHealth: @escaping () -> Void = {}
    ) {
        self.snapshot = snapshot
        self.intraday = intraday
        self.sleepExpertReport = sleepExpertReport
        self.isSyncing = isSyncing
        self.onSyncHealth = onSyncHealth
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HairlineDivider()

            sleepStagesSection

            HairlineDivider()

            seesawSection

            HairlineDivider()

            bedtimeAndTonightSection

            if let report = sleepExpertReport {
                HairlineDivider()

                interExpertCouncilSection(report: report)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 32)
    }

    // MARK: - Window Bounds (Strictly Watch TZ)

    private var sleepWindow: (start: Int64, end: Int64, tzMin: Int)? {
        let tz = snapshot.tzOffsetMin ?? intraday?.sleepSegments.first?.tzOffsetMin ?? -480
        if let s = snapshot.mainStartUtcEpoch, let e = snapshot.mainEndUtcEpoch, e > s {
            return (s, e, tz)
        }
        if let blocks = intraday?.sleepStageBlocks.filter(\.isStagedBlock),
           let s = blocks.map(\.startUtcEpoch).min(),
           let e = blocks.map(\.endUtcEpoch).max(),
           e > s {
            return (s, e, tz)
        }
        if let hrs = intraday?.overnightHR,
           let s = hrs.first?.tsUtcEpoch,
           let e = hrs.last?.tsUtcEpoch,
           e > s {
            return (s, e, tz)
        }
        if let hrvs = intraday?.overnightHRV,
           let s = hrvs.first?.tsUtcEpoch,
           let e = hrvs.last?.tsUtcEpoch,
           e > s {
            return (s, e, tz)
        }
        return nil
    }

    // MARK: - 1. Scrubbable Minute-by-Minute Vertical-Tick Hypnogram

    private var sleepStagesSection: some View {
        let deepMin = snapshot.deepMin.finiteOrNil
        let totalRem = snapshot.remMin.finiteOrNil
        let lateRem = snapshot.lateC3C5RemMin.finiteOrNil
        let isRemCutShort = (lateRem ?? 0.0) < 25.0
        let remDotColor = isRemCutShort ? CorosColors.amber : CorosColors.mint

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("SLEEP STAGES")
                    .font(CorosFonts.microLabel)
                    .tracking(1.3)
                    .foregroundStyle(CorosColors.primaryText)

                Spacer()

                if let win = sleepWindow {
                    let sTxt = WatchClock.formatHHMM(epochSeconds: win.start, tzOffsetMin: win.tzMin)
                    let eTxt = WatchClock.formatHHMM(epochSeconds: win.end, tzOffsetMin: win.tzMin)
                    Text("\(CorosFormat.shortMonthDay(snapshot.bioDate)) · \(sTxt) - \(eTxt)")
                        .font(CorosFonts.microAxis)
                        .tracking(1.0)
                        .foregroundStyle(CorosColors.mutedLabel)
                }
            }

            // Crisp micro-legend explaining physical repair vs dream cycles
            HStack(spacing: 12) {
                legendDot(color: CorosColors.deepBlue, text: "Deep · body repair")
                legendDot(color: remDotColor, text: isRemCutShort ? "REM · early cycles" : "REM · brain & mood reset")
            }

            HStack {
                let deepLabel = deepMin.map { String(format: "DEEP %.0fM · %@", $0, $0 >= 30 ? "PROTECTED" : "LOW") } ?? "DEEP --"
                Text(deepLabel)
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(CorosColors.deepBlue)

                Spacer()

                let remLabel: String = {
                    if let tot = totalRem, let late = lateRem {
                        return String(format: "REM %.0fM · %.0fM LATE", tot, late)
                    }
                    if let tot = totalRem {
                        return String(format: "REM %.0fM", tot)
                    }
                    if let late = lateRem {
                        return String(format: "LATE REM %.0fM", late)
                    }
                    return "REM --"
                }()
                Text(remLabel)
                    .font(CorosFonts.microAxis)
                    .tracking(1.0)
                    .foregroundStyle(remDotColor)
            }
            .padding(.bottom, 2)

            if let win = sleepWindow {
                let stagedBlocks = (intraday?.sleepStageBlocks ?? []).filter(\.isStagedBlock)
                HypnogramTickCanvas(
                    windowStart: win.start,
                    windowEnd: win.end,
                    tzOffsetMin: win.tzMin,
                    blocks: stagedBlocks,
                    remColor: remDotColor
                )
            } else {
                Text("No staged sleep blocks recorded for this date.")
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.mutedLabel)
                    .padding(.vertical, 20)
            }

            // Dynamic 1-sentence takeaway connecting Deep vs. late REM split to waking feel
            Text(PersonalResearchEngine.sleepStagesTakeaway(snapshot: snapshot))
                .font(CorosFonts.bodySecondary)
                .foregroundStyle(CorosColors.secondaryText)
                .lineSpacing(2)
                .padding(.top, 4)
        }
    }

    // MARK: - 2. Overnight HR & HRV Seesaw (Safe HR-Missing Fallback + Scrubbing + Hold Lens)

    private var seesawSection: some View {
        let win = sleepWindow
        let validHR: [IntradayHRSample] = {
            guard let w = win else { return [] }
            return (intraday?.overnightHR ?? []).filter {
                $0.hrBpm.isFinite && $0.tsUtcEpoch >= w.start && $0.tsUtcEpoch <= w.end
            }
        }()
        let validHRV: [IntradayHRVSample] = {
            guard let w = win else { return [] }
            return (intraday?.overnightHRV ?? []).filter {
                $0.hrvMs.isFinite && $0.tsUtcEpoch >= w.start && $0.tsUtcEpoch <= w.end
            }
        }()
        let hasHrCurve = validHR.count >= 2
        // Safety belt: reconcile metrics directly from the plotted HR/HRV curves if snapshot lacked them
        let unifiedFallback: UnifiedOvernightHRMetrics? = {
            guard hasHrCurve, let w = win,
                  (snapshot.nnHrBpm == nil || snapshot.hrHrvAntiphaseR == nil || snapshot.lemursNadirBinPct == nil || snapshot.hrDipSlopeFirst3h == nil)
            else { return nil }
            return SleepPhysicsEngine.computeUnifiedOvernightMetrics(
                hrSamples: validHR,
                hrvSamples: validHRV,
                mainStartUtc: w.start,
                mainEndUtc: w.end
            )
        }()
        let effNnHr = snapshot.nnHrBpm ?? unifiedFallback?.nnHrResult.nnHrBpm
        let effAntiphaseR = snapshot.hrHrvAntiphaseR ?? unifiedFallback?.hrHrvAntiphaseR
        let effNadirPct = snapshot.lemursNadirBinPct ?? unifiedFallback?.lemursNadirBinPct
        let effDip3h = snapshot.hrDipSlopeFirst3h ?? unifiedFallback?.hrDipSlopeFirst3h

        return VStack(alignment: .leading, spacing: 10) {
            if hasHrCurve {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("OVERNIGHT HR & HRV SEESAW")
                            .font(CorosFonts.microLabel)
                            .tracking(1.3)
                            .foregroundStyle(CorosColors.primaryText)

                        HStack(spacing: 12) {
                            legendDash(color: CorosColors.coral, text: "HR bpm")
                            legendDash(color: CorosColors.mint, text: "HRV ms")
                        }
                    }

                    Spacer()

                    Button {
                        CorosHaptics.light()
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.85)) {
                            showSeesawLens.toggle()
                        }
                    } label: {
                        Image(systemName: showSeesawLens ? "xmark.circle" : "info.circle")
                            .font(.system(size: 14, weight: .light))
                            .foregroundStyle(showSeesawLens ? CorosColors.primaryText : CorosColors.mutedLabel)
                            .frame(width: 28, height: 28)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("button_seesaw_info")
                }
                .contentShape(Rectangle())
                .onLongPressGesture(minimumDuration: 0.24) {
                    CorosHaptics.medium()
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.85)) {
                        showSeesawLens.toggle()
                    }
                }
            } else {
                // Safe HR-Missing Fallback Header + 1-Tap SYNC HEALTH
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("OVERNIGHT HRV · WAITING FOR APPLE HEALTH HR")
                            .font(CorosFonts.microAxis)
                            .tracking(1.0)
                            .foregroundStyle(CorosColors.amber)
                            .fixedSize(horizontal: false, vertical: true)
                        legendDash(color: CorosColors.mint, text: "HRV ms (3-min HR not yet synced)")
                    }

                    Spacer(minLength: 6)

                    Button {
                        CorosHaptics.light()
                        onSyncHealth()
                    } label: {
                        HStack(spacing: 5) {
                            if isSyncing {
                                ProgressView()
                                    .controlSize(.mini)
                                    .tint(CorosColors.mint)
                            }
                            Text(isSyncing ? "SYNCING" : "SYNC HEALTH")
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .tracking(0.9)
                                .foregroundStyle(CorosColors.mint)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5.5)
                        .background(
                            Capsule()
                                .fill(CorosColors.mint.opacity(0.10))
                                .overlay(Capsule().stroke(CorosColors.mint.opacity(0.45), lineWidth: 0.7))
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(isSyncing)
                    .accessibilityIdentifier("button_sync_health_fallback")
                }
            }

            if showSeesawLens && hasHrCurve {
                seesawLensCard(antiphaseR: effAntiphaseR, nadirPct: effNadirPct)
                    .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
            }

            if let w = win {
                SeesawDualLineCanvas(
                    windowStart: w.start,
                    windowEnd: w.end,
                    tzOffsetMin: w.tzMin,
                    hrSamples: validHR,
                    hrvSamples: validHRV,
                    hrDipSlopeFirst3h: effDip3h,
                    lemursNadirBinPct: effNadirPct
                )
            } else {
                Text("No overnight HR/HRV stream available.")
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.mutedLabel)
                    .padding(.vertical, 20)
            }

            if hasHrCurve {
                seesawVerdictText(antiphaseR: effAntiphaseR, nnHr: effNnHr)
                    .padding(.top, 2)
            } else {
                Text(
                    snapshot.nnHrBpm != nil
                        ? String(format: "COROS reported a %.1f bpm sleeping floor; tap SYNC HEALTH once Apple Health receives your 3-min overnight heart rate curve.", snapshot.nnHrBpm!)
                        : "Overnight HRV arrived from COROS, while Apple Health hasn't written your 3-min heart rate curve yet. Tap SYNC HEALTH to pull it in."
                )
                .font(CorosFonts.bodySecondary)
                .foregroundStyle(CorosColors.secondaryText)
                .lineSpacing(2)
            }
        }
    }

    private func seesawLensCard(antiphaseR: Double?, nadirPct: Double?) -> some View {
        let reconciledSnap = DailyStateSnapshot(
            bioDate: snapshot.bioDate,
            hasMainSleep: snapshot.hasMainSleep,
            mainStartUtcEpoch: snapshot.mainStartUtcEpoch,
            mainEndUtcEpoch: snapshot.mainEndUtcEpoch,
            tzOffsetMin: snapshot.tzOffsetMin,
            asleepMin: snapshot.asleepMin,
            deepMin: snapshot.deepMin,
            lightMin: snapshot.lightMin,
            remMin: snapshot.remMin,
            awakeMin: snapshot.awakeMin,
            lateC3C5RemMin: snapshot.lateC3C5RemMin,
            nnHrBpm: snapshot.nnHrBpm,
            isBelow50Floor: snapshot.isBelow50Floor,
            hrvMeanMs: snapshot.hrvMeanMs,
            hrvZscore28d: snapshot.hrvZscore28d,
            hrvRmssdDiff7d: snapshot.hrvRmssdDiff7d,
            hrDipSlopeFirst3h: snapshot.hrDipSlopeFirst3h,
            hrHrvAntiphaseR: antiphaseR,
            lemursNadirBinPct: nadirPct,
            onsetStress60mMean: snapshot.onsetStress60mMean,
            inSleepStressMean: snapshot.inSleepStressMean,
            markovEntropyRate: snapshot.markovEntropyRate,
            sleepDebt3dMin: snapshot.sleepDebt3dMin,
            pdlmoHr: snapshot.pdlmoHr,
            absMistimingHr: snapshot.absMistimingHr,
            isTravelAway: snapshot.isTravelAway,
            isPostReturnWindow: snapshot.isPostReturnWindow,
            daysSinceReturn: snapshot.daysSinceReturn,
            isStrainTrough: snapshot.isStrainTrough,
            hasNap: snapshot.hasNap,
            napTotalMin: snapshot.napTotalMin,
            cycleTrimpLag0: snapshot.cycleTrimpLag0,
            cycleTrimp72hMax: snapshot.cycleTrimp72hMax,
            lastHighTrimpCycleEndUtc: snapshot.lastHighTrimpCycleEndUtc,
            tonightFloorForecastBpm: snapshot.tonightFloorForecastBpm,
            tonightFloorBandBpm: snapshot.tonightFloorBandBpm,
            equilibrium: snapshot.equilibrium,
            verdictLine: snapshot.verdictLine,
            seesawVerdictLine: snapshot.seesawVerdictLine
        )
        let lens = PersonalResearchEngine.seesawDiscoveryLens(snapshot: reconciledSnap)
        let accent = CorosColors.accent(for: lens.tone)

        return VStack(alignment: .leading, spacing: 8) {
            Rectangle().fill(accent.opacity(0.5)).frame(height: 0.7)
            Text(lens.eyebrow)
                .font(CorosFonts.microAxis)
                .tracking(1.1)
                .foregroundStyle(accent)
            Text(lens.headline)
                .font(.system(size: 14.5, weight: .semibold, design: .default))
                .foregroundStyle(CorosColors.primaryText)

            VStack(spacing: 4) {
                ForEach(lens.contrastPoints) { pt in
                    HStack {
                        Text(pt.label)
                            .font(.system(size: 9.0, weight: .regular, design: .monospaced))
                            .foregroundStyle(CorosColors.mutedLabel)
                        Spacer()
                        Text(pt.value)
                            .font(.system(size: 11.0, weight: .medium, design: .monospaced))
                            .foregroundStyle(CorosColors.accent(for: pt.tone))
                    }
                }
            }

            Text(lens.researchNote)
                .font(CorosFonts.bodySecondary)
                .foregroundStyle(CorosColors.secondaryText)
                .lineSpacing(2)

            Rectangle().fill(CorosColors.hairline).frame(height: 0.6)
        }
        .padding(.vertical, 6)
        .background(accent.opacity(0.04))
        .contentShape(Rectangle())
        .onTapGesture {
            CorosHaptics.light()
            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                showSeesawLens = false
            }
        }
    }

    private func seesawVerdictText(antiphaseR: Double?, nnHr: Double?) -> some View {
        let state = SeesawState.classify(antiphaseR: antiphaseR)
        let prefix: String
        let line: String
        switch state {
        case .calm:
            prefix = "CALM SEESAW"
            line = CrashAndForecastEngine.makeSeesawVerdictLine(antiphaseR: antiphaseR, nnHrBpm: nnHr)
        case .normal:
            prefix = "BALANCED SEESAW"
            line = CrashAndForecastEngine.makeSeesawVerdictLine(antiphaseR: antiphaseR, nnHrBpm: nnHr)
        case .reactive:
            prefix = "REACTIVE SEESAW"
            line = CrashAndForecastEngine.makeSeesawVerdictLine(antiphaseR: antiphaseR, nnHrBpm: nnHr)
        case nil:
            prefix = "OVERNIGHT CURVE"
            if let floor = nnHr {
                line = String(format: "Sleeping heart rate hit %.1f bpm overnight alongside your HRV stream—pair with a full night of HRV to score seesaw coupling.", floor)
            } else {
                line = "Your heart rate and HRV curves are both live above—drag across the chart to inspect any timestamp."
            }
        }

        return (
            Text(prefix)
                .font(.system(size: 13.5, weight: .semibold, design: .default))
                .foregroundStyle(CorosColors.primaryText)
            + Text(" · \(line)")
                .font(.system(size: 13.5, weight: .regular, design: .default))
                .foregroundStyle(CorosColors.secondaryText)
        )
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - 3. Bedtime & Tonight Hardware Gauges + Plain-English Captions

    private var bedtimeAndTonightSection: some View {
        let stress = snapshot.onsetStress60mMean.finiteOrNil
        let stressColor: Color
        let stressStateText: String
        if let s = stress {
            if s < 30.0 {
                stressColor = CorosColors.mint
                stressStateText = "CALM"
            } else if s < 38.0 {
                stressColor = CorosColors.amber
                stressStateText = "ELEVATED"
            } else {
                stressColor = CorosColors.coral
                stressStateText = "WIRED"
            }
        } else {
            stressColor = CorosColors.mutedLabel
            stressStateText = "NO DATA"
        }

        let predBpm = snapshot.tonightFloorForecastBpm.finiteOrNil
        let bandBpm = snapshot.tonightFloorBandBpm.finiteOrNil ?? 2.33

        return VStack(alignment: .leading, spacing: 18) {
            Text("BEDTIME & TONIGHT")
                .font(CorosFonts.microLabel)
                .tracking(1.3)
                .foregroundStyle(CorosColors.primaryText)

            // Pre-Bed Stress 48-segment hardware tick gauge + plain-English takeaway
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 10) {
                    Text("PRE-BED STRESS")
                        .font(CorosFonts.microAxis)
                        .tracking(1.1)
                        .foregroundStyle(CorosColors.mutedLabel)

                    if let s = stress {
                        Text(String(format: "%.0f · %@", s, stressStateText))
                            .font(CorosFonts.microLabel)
                            .monospacedDigit()
                            .foregroundStyle(stressColor)
                    } else {
                        Text("--")
                            .font(CorosFonts.microLabel)
                            .foregroundStyle(CorosColors.mutedLabel)
                    }

                    Spacer()

                    Text("TARGET <30")
                        .font(CorosFonts.microAxis)
                        .foregroundStyle(CorosColors.mutedLabel)
                }

                Canvas { context, size in
                    let segments = 48
                    let spacing: CGFloat = 3.0
                    let barW = max(1.5, (size.width - CGFloat(segments - 1) * spacing) / CGFloat(segments))
                    let barH = size.height
                    let frac = stress.map { min(1.0, max(0.0, $0 / 65.0)) } ?? 0.0
                    let litCount = stress != nil ? max(1, Int((frac * Double(segments)).rounded())) : 0
                    let targetSeg = Int((30.0 / 65.0 * Double(segments)).rounded())

                    for i in 0..<segments {
                        let x = CGFloat(i) * (barW + spacing)
                        let rect = CGRect(x: x, y: 0, width: barW, height: barH)
                        let path = Path(roundedRect: rect, cornerRadius: 1.0)
                        if i < litCount {
                            context.fill(path, with: .color(stressColor))
                        } else {
                            context.fill(path, with: .color(Color(hex: 0x22262D)))
                        }
                        if i == targetSeg {
                            var mark = Path()
                            mark.move(to: CGPoint(x: x + barW * 0.5, y: -2))
                            mark.addLine(to: CGPoint(x: x + barW * 0.5, y: barH + 2))
                            context.stroke(mark, with: .color(CorosColors.mint.opacity(0.65)), lineWidth: 1.0)
                        }
                    }
                }
                .frame(height: 13)

                Text(PersonalResearchEngine.bedtimeStressCaption(onsetStress: stress))
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(1.8)
            }

            // Tonight Floor range gauge ([ lower —●— upper ] ±2.3 bpm) + 50 bpm cliff mark + plain-English caption
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 10) {
                    Text("TONIGHT FLOOR")
                        .font(CorosFonts.microAxis)
                        .tracking(1.1)
                        .foregroundStyle(CorosColors.mutedLabel)

                    if let p = predBpm {
                        Text(String(format: "%.1f BPM", p))
                            .font(CorosFonts.microLabel)
                            .monospacedDigit()
                            .foregroundStyle(p < 50.0 ? CorosColors.mint : CorosColors.amber)
                        Spacer()
                        Text(String(format: "±%.1f BPM", bandBpm))
                            .font(CorosFonts.microAxis)
                            .monospacedDigit()
                            .foregroundStyle(CorosColors.mutedLabel)
                    } else {
                        Text("--")
                            .font(CorosFonts.microLabel)
                            .foregroundStyle(CorosColors.mutedLabel)
                    }
                }

                Canvas { context, size in
                    let midY = size.height / 2.0
                    let minBpm = 40.0
                    let maxBpm = 62.0
                    let span = maxBpm - minBpm

                    let mapX: (Double) -> CGFloat = { bpm in
                        let norm = min(1.0, max(0.0, (bpm - minBpm) / span))
                        return CGFloat(norm) * size.width
                    }

                    var baseLine = Path()
                    baseLine.move(to: CGPoint(x: 0, y: midY))
                    baseLine.addLine(to: CGPoint(x: size.width, y: midY))
                    context.stroke(baseLine, with: .color(Color(hex: 0x262A32)), lineWidth: 0.75)

                    let ticks = 48
                    for i in 0...ticks {
                        let x = (CGFloat(i) / CGFloat(ticks)) * size.width
                        var t = Path()
                        t.move(to: CGPoint(x: x, y: midY - 4.0))
                        t.addLine(to: CGPoint(x: x, y: midY + 4.0))
                        context.stroke(t, with: .color(Color(hex: 0x22262E)), lineWidth: 0.6)
                    }

                    // 50 BPM cliff tick
                    let x50 = mapX(50.0)
                    var cliff = Path()
                    cliff.move(to: CGPoint(x: x50, y: 1))
                    cliff.addLine(to: CGPoint(x: x50, y: size.height - 1))
                    context.stroke(cliff, with: .color(CorosColors.mint.opacity(0.45)), style: StrokeStyle(lineWidth: 0.9, dash: [2, 2]))

                    guard let pred = predBpm else { return }
                    let loX = mapX(pred - bandBpm)
                    let hiX = mapX(pred + bandBpm)
                    let cx = mapX(pred)

                    var rangeLine = Path()
                    rangeLine.move(to: CGPoint(x: loX, y: midY))
                    rangeLine.addLine(to: CGPoint(x: hiX, y: midY))
                    context.stroke(rangeLine, with: .color(CorosColors.secondaryText.opacity(0.75)), lineWidth: 1.0)

                    let bH: CGFloat = 6.5
                    let bCap: CGFloat = 3.5
                    var brackets = Path()
                    brackets.move(to: CGPoint(x: loX + bCap, y: midY - bH))
                    brackets.addLine(to: CGPoint(x: loX, y: midY - bH))
                    brackets.addLine(to: CGPoint(x: loX, y: midY + bH))
                    brackets.addLine(to: CGPoint(x: loX + bCap, y: midY + bH))

                    brackets.move(to: CGPoint(x: hiX - bCap, y: midY - bH))
                    brackets.addLine(to: CGPoint(x: hiX, y: midY - bH))
                    brackets.addLine(to: CGPoint(x: hiX, y: midY + bH))
                    brackets.addLine(to: CGPoint(x: hiX - bCap, y: midY + bH))
                    context.stroke(brackets, with: .color(CorosColors.secondaryText), lineWidth: 1.0)

                    let dotColor = pred < 50.0 ? CorosColors.mint : CorosColors.primaryText
                    let glowR: CGFloat = 9.0
                    let glowRect = CGRect(x: cx - glowR, y: midY - glowR, width: glowR * 2, height: glowR * 2)
                    context.fill(
                        Path(ellipseIn: glowRect),
                        with: .radialGradient(
                            Gradient(colors: [dotColor.opacity(0.45), .clear]),
                            center: CGPoint(x: cx, y: midY),
                            startRadius: 1,
                            endRadius: glowR
                        )
                    )
                    let dotR: CGFloat = 3.8
                    let dotRect = CGRect(x: cx - dotR, y: midY - dotR, width: dotR * 2, height: dotR * 2)
                    context.fill(Path(ellipseIn: dotRect), with: .color(dotColor))
                }
                .frame(height: 22)

                Text(PersonalResearchEngine.tonightForecastCaption(predictedBpm: predBpm, bandBpm: bandBpm, onsetStress: stress))
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(1.8)
            }
        }
    }

    private func legendDot(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text)
                .font(.system(size: 10.5, weight: .regular, design: .default))
                .foregroundStyle(CorosColors.mutedLabel)
        }
    }

    private func legendDash(color: Color, text: String) -> some View {
        HStack(spacing: 5) {
            Capsule().fill(color).frame(width: 11, height: 2.0)
            Text(text)
                .font(.system(size: 10.5, weight: .regular, design: .default))
                .foregroundStyle(CorosColors.mutedLabel)
        }
    }

    // MARK: - 4. Sleep Expert + Personal Twin Inter-Expert Council Brief (Pure-OLED Hairline Style)

    private func interExpertCouncilSection(report: SleepExpertReport) -> some View {
        let sleepBrief = report.sleepExpert
        let twinBrief = report.athleteTwin
        let sleepAccent = CorosColors.accent(for: sleepBrief.tone)
        let twinAccent = CorosColors.accent(for: twinBrief.tone)

        return VStack(alignment: .leading, spacing: 20) {
            // A. Sleep Expert ML Brief
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 8) {
                    Text(sleepBrief.title.uppercased())
                        .font(CorosFonts.microLabel)
                        .tracking(1.3)
                        .foregroundStyle(sleepAccent)

                    Spacer(minLength: 8)

                    if let scoreLabel = sleepBrief.primaryScoreLabel, !scoreLabel.isEmpty {
                        Text(scoreLabel.uppercased())
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(sleepAccent)
                    } else if let q = report.sleepQualityScore {
                        Text("\(Int(q.rounded())) / 100")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(sleepAccent)
                    }
                }

                Text(sleepBrief.headline)
                    .font(.system(size: 15.5, weight: .semibold, design: .default))
                    .foregroundStyle(CorosColors.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Text(sleepBrief.coachSummary)
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.secondaryText)
                    .lineSpacing(2.4)
                    .fixedSize(horizontal: false, vertical: true)

                if !sleepBrief.topDrivers.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(sleepBrief.topDrivers.prefix(3)) { driver in
                                let dColor = CorosColors.accent(for: driver.tone)
                                HStack(spacing: 4.5) {
                                    Circle().fill(dColor).frame(width: 5, height: 5)
                                    Text(driver.label)
                                        .font(.system(size: 10.5, weight: .regular, design: .default))
                                        .foregroundStyle(CorosColors.secondaryText)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .overlay(Capsule().stroke(CorosColors.hairline, lineWidth: 0.7))
                            }
                        }
                    }
                    .padding(.top, 2)
                }

                HStack(alignment: .top, spacing: 10) {
                    Rectangle().fill(sleepAccent.opacity(0.80)).frame(width: 1.5)
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text("TONIGHT TARGET")
                            .font(CorosFonts.microAxis)
                            .tracking(1.1)
                            .foregroundStyle(sleepAccent)
                        Text(report.tonightTarget)
                            .font(CorosFonts.bodySecondary)
                            .foregroundStyle(CorosColors.primaryText.opacity(0.92))
                            .lineSpacing(2.1)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, 2)
            }

            HairlineDivider()

            // B. Personal Twin Holistic Conference (`PersonalProfileStore.current.athleteExpertTitle`)
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 8) {
                    Text(twinBrief.title.uppercased())
                        .font(CorosFonts.microLabel)
                        .tracking(1.3)
                        .foregroundStyle(twinAccent)

                    Spacer(minLength: 8)

                    if let ready = report.holisticReadinessScore {
                        Text("READY \(Int(ready.rounded()))")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(twinAccent)
                    } else if let label = twinBrief.primaryScoreLabel {
                        Text(label.uppercased())
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(twinAccent)
                    }
                }

                Text(report.conference.consensusHeadline)
                    .font(.system(size: 15.5, weight: .semibold, design: .default))
                    .foregroundStyle(CorosColors.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Text(report.conference.consensusSummary)
                    .font(CorosFonts.bodySecondary)
                    .foregroundStyle(CorosColors.primaryText.opacity(0.90))
                    .lineSpacing(2.4)
                    .fixedSize(horizontal: false, vertical: true)

                if let soreSummary = report.recentSoreRegionsSummary, !soreSummary.isEmpty {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(CorosColors.amber)
                            .frame(width: 5.5, height: 5.5)
                        Text(soreSummary)
                            .font(CorosFonts.microAxis)
                            .tracking(0.6)
                            .foregroundStyle(CorosColors.amber)
                            .lineLimit(2)
                    }
                    .padding(.top, 2)
                }

                HStack(alignment: .top, spacing: 10) {
                    Rectangle().fill(CorosColors.mint.opacity(0.75)).frame(width: 1.5)
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text("WHAT'S IMPROVING")
                            .font(CorosFonts.microAxis)
                            .tracking(1.1)
                            .foregroundStyle(CorosColors.mint)
                        Text(report.whatsImproving)
                            .font(CorosFonts.bodySecondary)
                            .foregroundStyle(CorosColors.secondaryText)
                            .lineSpacing(2.1)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, 2)

                HStack(alignment: .top, spacing: 10) {
                    Rectangle().fill(twinAccent.opacity(0.85)).frame(width: 1.5)
                    VStack(alignment: .leading, spacing: 2.5) {
                        Text("HIGHEST-LEVERAGE MOVE")
                            .font(CorosFonts.microAxis)
                            .tracking(1.1)
                            .foregroundStyle(twinAccent)
                        Text(twinBrief.actionableMove)
                            .font(CorosFonts.bodySecondary)
                            .foregroundStyle(CorosColors.primaryText.opacity(0.92))
                            .lineSpacing(2.1)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .accessibilityIdentifier("sleep_expert_council_section")
    }
}

// MARK: - Scrubbable Minute-by-Minute Hypnogram Vertical-Tick Canvas

private struct HypnogramTickCanvas: View {
    let windowStart: Int64
    let windowEnd: Int64
    let tzOffsetMin: Int
    let blocks: [SleepStageBlockRecord]
    let remColor: Color

    @State private var scrubFraction: CGFloat? = nil
    @State private var lastScrubStage: SleepStage? = nil

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    Canvas { context, size in
                        let w = size.width
                        let h = size.height
                        guard w > 10, h > 20, windowEnd > windowStart else { return }

                        let durationSec = Double(windowEnd - windowStart)

                        let guideYs: [CGFloat] = [0.02, 0.28, 0.50, 0.72, 0.96]
                        for gy in guideYs {
                            var line = Path()
                            line.move(to: CGPoint(x: 0, y: h * gy))
                            line.addLine(to: CGPoint(x: w, y: h * gy))
                            context.stroke(line, with: .color(Color(hex: 0x16191F)), lineWidth: 0.5)
                        }

                        let stepPx: CGFloat = 2.6
                        let cols = Int(w / stepPx)
                        guard cols > 0 else { return }

                        var blockIdx = 0
                        for col in 0..<cols {
                            let x = CGFloat(col) * stepPx + stepPx * 0.5
                            let frac = Double(x / w)
                            let ts = windowStart + Int64(frac * durationSec)

                            while blockIdx < blocks.count && blocks[blockIdx].endUtcEpoch < ts {
                                blockIdx += 1
                            }
                            guard blockIdx < blocks.count else { break }
                            let blk = blocks[blockIdx]
                            guard ts >= blk.startUtcEpoch && ts <= blk.endUtcEpoch else { continue }

                            let y0: CGFloat
                            let y1: CGFloat
                            let color: Color
                            let lw: CGFloat
                            switch blk.stage {
                            case .awake:
                                y0 = h * 0.02; y1 = h * 0.28; color = CorosColors.primaryText; lw = 1.3
                            case .rem:
                                y0 = h * 0.28; y1 = h * 0.72; color = remColor; lw = 1.4
                            case .light:
                                y0 = h * 0.50; y1 = h * 0.72; color = CorosColors.lightSlate; lw = 1.15
                            case .deep:
                                y0 = h * 0.72; y1 = h * 0.96; color = CorosColors.deepBlue; lw = 1.4
                            case .inBed, .asleepUnspecified:
                                continue
                            }

                            var tick = Path()
                            tick.move(to: CGPoint(x: x, y: y0))
                            tick.addLine(to: CGPoint(x: x, y: y1))
                            context.stroke(tick, with: .color(color), lineWidth: lw)
                        }

                        if let sf = scrubFraction {
                            let sx = sf * w
                            var hair = Path()
                            hair.move(to: CGPoint(x: sx, y: 0))
                            hair.addLine(to: CGPoint(x: sx, y: h))
                            context.stroke(hair, with: .color(CorosColors.primaryText.opacity(0.85)), lineWidth: 1.0)
                        }
                    }

                    if let sf = scrubFraction {
                        let ts = windowStart + Int64(Double(sf) * Double(windowEnd - windowStart))
                        let clock = WatchClock.formatHHMM(epochSeconds: ts, tzOffsetMin: tzOffsetMin)
                        let stage = stageAt(ts: ts)
                        let (stageName, stageColor): (String, Color) = {
                            switch stage {
                            case .deep: return ("DEEP", CorosColors.deepBlue)
                            case .rem: return ("REM", remColor)
                            case .light: return ("LIGHT", CorosColors.secondaryText)
                            case .awake: return ("AWAKE", CorosColors.primaryText)
                            default: return ("SLEEP", CorosColors.mutedLabel)
                            }
                        }()

                        HStack(spacing: 5) {
                            Text(clock)
                                .foregroundStyle(CorosColors.primaryText)
                            Text("·")
                                .foregroundStyle(CorosColors.mutedLabel)
                            Text(stageName)
                                .foregroundStyle(stageColor)
                        }
                        .font(CorosFonts.microAxis)
                        .monospacedDigit()
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(Color(hex: 0x0D0F14))
                                .overlay(Capsule().stroke(CorosColors.hairline, lineWidth: 0.6))
                        )
                        .position(
                            x: min(max(52, sf * geo.size.width), geo.size.width - 52),
                            y: 12
                        )
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let f = min(1.0, max(0.0, value.location.x / max(1, geo.size.width)))
                            scrubFraction = f
                            let ts = windowStart + Int64(Double(f) * Double(windowEnd - windowStart))
                            let st = stageAt(ts: ts)
                            if st != lastScrubStage {
                                lastScrubStage = st
                                CorosHaptics.selection()
                            }
                        }
                        .onEnded { _ in
                            scrubFraction = nil
                            lastScrubStage = nil
                        }
                )
            }
            .frame(height: 118)

            TimeAxisRulerView(windowStart: windowStart, windowEnd: windowEnd, tzOffsetMin: tzOffsetMin)
        }
    }

    private func stageAt(ts: Int64) -> SleepStage? {
        blocks.first(where: { ts >= $0.startUtcEpoch && ts <= $0.endUtcEpoch })?.stage
    }
}

// MARK: - Scrubbable Overnight HR & HRV Dual-Line Seesaw Canvas (Safe HR-Missing Fallback)

private struct SeesawDualLineCanvas: View {
    let windowStart: Int64
    let windowEnd: Int64
    let tzOffsetMin: Int
    let hrSamples: [IntradayHRSample]
    let hrvSamples: [IntradayHRVSample]
    let hrDipSlopeFirst3h: Double?
    let lemursNadirBinPct: Double?

    @State private var scrubFraction: CGFloat? = nil

    var body: some View {
        let durSec = max(1.0, Double(windowEnd - windowStart))
        let hasHR = hrSamples.count >= 2

        VStack(spacing: 4) {
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    Canvas { context, size in
                        let w = size.width
                        let h = size.height
                        guard w > 20, h > 30 else { return }

                        let padTop: CGFloat = 20
                        let padBottom: CGFloat = 18
                        let plotH = h - padTop - padBottom

                        let mapX: (Int64) -> CGFloat = { ts in
                            let f = min(1.0, max(0.0, Double(ts - windowStart) / durSec))
                            return CGFloat(f) * w
                        }

                        // Top hairline
                        var topLine = Path()
                        topLine.move(to: CGPoint(x: 0, y: 0.5))
                        topLine.addLine(to: CGPoint(x: w, y: 0.5))
                        context.stroke(topLine, with: .color(CorosColors.hairline), lineWidth: 0.5)

                        // Only render 3H COOLING band & 50 BPM FLOOR line when HR samples actually exist!
                        if hasHR {
                            let coolEndTs = min(windowEnd, windowStart + 10_800)
                            let coolW = mapX(coolEndTs)
                            if coolW > 4 {
                                let bandRect = CGRect(x: 0, y: 0, width: coolW, height: h)
                                context.fill(Path(bandRect), with: .color(Color(hex: 0x0B0D11)))
                                var stripeX: CGFloat = 2
                                while stripeX < coolW {
                                    var sPath = Path()
                                    sPath.move(to: CGPoint(x: stripeX, y: 0))
                                    sPath.addLine(to: CGPoint(x: stripeX, y: h))
                                    context.stroke(sPath, with: .color(Color(hex: 0x171A20)), lineWidth: 0.6)
                                    stripeX += 3.0
                                }
                                var rightEdge = Path()
                                rightEdge.move(to: CGPoint(x: coolW, y: 0))
                                rightEdge.addLine(to: CGPoint(x: coolW, y: h))
                                context.stroke(rightEdge, with: .color(Color(hex: 0x22262E)), lineWidth: 0.5)
                            }

                            let coolLabelText = hrDipSlopeFirst3h.finiteOrNil.map { String(format: "3H COOLING %+.1f/HR", $0) }
                                ?? "3H COOLING"
                            context.draw(
                                Text(coolLabelText)
                                    .font(CorosFonts.microAxis)
                                    .foregroundStyle(CorosColors.mutedLabel),
                                at: CGPoint(x: 6, y: 10),
                                anchor: .leading
                            )
                        }

                        // HR Y-scale
                        let hrVals = hrSamples.map(\.hrBpm)
                        let minHrRaw = hrVals.min() ?? 46.0
                        let maxHrRaw = hrVals.max() ?? 62.0
                        let hrLo = min(minHrRaw - 3.5, 44.0)
                        let hrHi = max(maxHrRaw + 3.5, 60.0)
                        let hrSpan = max(8.0, hrHi - hrLo)

                        let mapHrY: (Double) -> CGFloat = { bpm in
                            let norm = min(1.0, max(0.0, (bpm - hrLo) / hrSpan))
                            return padTop + plotH * CGFloat(1.0 - norm)
                        }

                        var floorLabelRect = CGRect.zero
                        if hasHR {
                            let floorY = mapHrY(50.0)
                            var floorPath = Path()
                            floorPath.move(to: CGPoint(x: 0, y: floorY))
                            floorPath.addLine(to: CGPoint(x: w, y: floorY))
                            context.stroke(
                                floorPath,
                                with: .color(CorosColors.mutedLabel.opacity(0.60)),
                                style: StrokeStyle(lineWidth: 0.75, dash: [3, 3])
                            )
                            // Permanently place `50 BPM` on the LEFT edge with top-left cooling avoidance
                            let placeFloorBelow = (floorY < 32.0)
                            let floorLabelY = placeFloorBelow ? min(h - 10, floorY + 9) : max(24, floorY - 8)
                            floorLabelRect = CGRect(x: 4, y: floorLabelY - 7, width: 52, height: 14)
                            context.fill(
                                Path(roundedRect: floorLabelRect, cornerRadius: 2),
                                with: .color(Color.black.opacity(0.72))
                            )
                            context.draw(
                                Text("50 BPM")
                                    .font(CorosFonts.microAxis)
                                    .foregroundStyle(CorosColors.mint.opacity(0.82)),
                                at: CGPoint(x: 6, y: floorLabelY),
                                anchor: .leading
                            )
                        }

                        // Mint HRV curve
                        if hrvSamples.count >= 2 {
                            let hrvVals = hrvSamples.map(\.hrvMs)
                            let hrvMin = hrvVals.min() ?? 40.0
                            let hrvMax = hrvVals.max() ?? 110.0
                            let hrvLo = hrvMin - 8.0
                            let hrvHi = hrvMax + 8.0
                            let hrvSpan = max(15.0, hrvHi - hrvLo)

                            let hrvPts: [CGPoint] = hrvSamples.map { s in
                                let norm = min(1.0, max(0.0, (s.hrvMs - hrvLo) / hrvSpan))
                                let y = padTop + plotH * CGFloat(0.12 + 0.76 * (1.0 - norm))
                                return CGPoint(x: mapX(s.tsUtcEpoch), y: y)
                            }
                            let hrvPath = smoothCatmullPath(points: hrvPts)
                            context.drawLayer { layer in
                                layer.addFilter(.blur(radius: 3))
                                layer.stroke(hrvPath, with: .color(CorosColors.mint.opacity(0.35)), lineWidth: 2.5)
                            }
                            context.stroke(
                                hrvPath,
                                with: .color(CorosColors.mint),
                                style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)
                            )

                            if !hasHR {
                                context.draw(
                                    Text(String(format: "%.0f MS PEAK", hrvMax))
                                        .font(CorosFonts.microAxis)
                                        .foregroundStyle(CorosColors.mint.opacity(0.75)),
                                    at: CGPoint(x: w - 4, y: 11),
                                    anchor: .trailing
                                )
                                context.draw(
                                    Text(String(format: "%.0f MS LOW", hrvMin))
                                        .font(CorosFonts.microAxis)
                                        .foregroundStyle(CorosColors.mutedLabel),
                                    at: CGPoint(x: w - 4, y: h - 9),
                                    anchor: .trailing
                                )
                            }
                        }

                        // Coral HR curve + white HR BOTTOM dot strictly pinned to CORAL HR curve minimum
                        if hasHR {
                            let smoothedHr: [(ts: Int64, bpm: Double)] = hrSamples.indices.map { i in
                                let lo = max(0, i - 1)
                                let hi = min(hrSamples.count - 1, i + 1)
                                var sum = 0.0
                                for k in lo...hi { sum += hrSamples[k].hrBpm }
                                return (hrSamples[i].tsUtcEpoch, sum / Double(hi - lo + 1))
                            }

                            let hrPts: [CGPoint] = smoothedHr.map { CGPoint(x: mapX($0.ts), y: mapHrY($0.bpm)) }
                            let hrPath = smoothCatmullPath(points: hrPts)
                            context.drawLayer { layer in
                                layer.addFilter(.blur(radius: 3))
                                layer.stroke(hrPath, with: .color(CorosColors.coral.opacity(0.38)), lineWidth: 2.6)
                            }
                            context.stroke(
                                hrPath,
                                with: .color(CorosColors.coral),
                                style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
                            )

                            // Align the nadir dot directly to `lemursNadirBinPct` (searching the local minimum within ±10% of the LEMURS bin)
                            // so the white dot's horizontal position and the `HR BOTTOM XX%` badge ALWAYS match visually!
                            let targetIdx: Int? = {
                                if let targetPct = lemursNadirBinPct.finiteOrNil {
                                    let targetTs = windowStart + Int64((targetPct / 100.0) * durSec)
                                    let tolSec = Int64(max(600.0, durSec * 0.10))
                                    let nearIndices = smoothedHr.indices.filter { abs(smoothedHr[$0].ts - targetTs) <= tolSec }
                                    if let localMin = nearIndices.min(by: { smoothedHr[$0].bpm < smoothedHr[$1].bpm }) {
                                        return localMin
                                    }
                                    return smoothedHr.indices.min(by: { abs(smoothedHr[$0].ts - targetTs) < abs(smoothedHr[$1].ts - targetTs) })
                                }
                                return smoothedHr.indices.min(by: { smoothedHr[$0].bpm < smoothedHr[$1].bpm })
                            }()

                            if let minIdx = targetIdx {
                                let minPt = hrPts[minIdx]
                                let minTs = smoothedHr[minIdx].ts
                                let computedPct = min(100.0, max(0.0, Double(minTs - windowStart) / durSec * 100.0))
                                let displayPct = lemursNadirBinPct.finiteOrNil ?? computedPct

                                let labelText = String(format: "HR BOTTOM %.0f%%", displayPct)
                                let pillW: CGFloat = 94
                                let pillH: CGFloat = 15
                                let coolingRect = CGRect(x: 0, y: 0, width: 132, height: 22)

                                // Choose cleanly above vs below dot with explicit collision avoidance against `50 BPM` & `3H COOLING`
                                var candY: CGFloat = (minPt.y > h * 0.56) ? max(18, minPt.y - 20) : min(h - 12, minPt.y + 20)
                                let candX = min(max(pillW * 0.5 + 4, minPt.x), w - pillW * 0.5 - 4)
                                var pillRect = CGRect(x: candX - pillW * 0.5, y: candY - pillH * 0.5, width: pillW, height: pillH)

                                if pillRect.intersects(floorLabelRect) || pillRect.intersects(coolingRect) {
                                    let flippedY: CGFloat = (candY < minPt.y) ? min(h - 12, minPt.y + 20) : max(24, minPt.y - 20)
                                    let flippedRect = CGRect(x: candX - pillW * 0.5, y: flippedY - pillH * 0.5, width: pillW, height: pillH)
                                    if !flippedRect.intersects(floorLabelRect) && !flippedRect.intersects(coolingRect) {
                                        candY = flippedY
                                        pillRect = flippedRect
                                    } else {
                                        // Shift safely right of left-edge labels
                                        let shiftedX = min(w - pillW * 0.5 - 4, max(candX, 66 + pillW * 0.5))
                                        pillRect = CGRect(x: shiftedX - pillW * 0.5, y: candY - pillH * 0.5, width: pillW, height: pillH)
                                    }
                                }

                                var leader = Path()
                                leader.move(to: minPt)
                                leader.addLine(to: CGPoint(x: minPt.x, y: candY > minPt.y ? pillRect.minY : pillRect.maxY))
                                context.stroke(leader, with: .color(CorosColors.primaryText.opacity(0.45)), lineWidth: 0.75)

                                let glowR: CGFloat = 9
                                let glowRect = CGRect(x: minPt.x - glowR, y: minPt.y - glowR, width: glowR * 2, height: glowR * 2)
                                context.fill(
                                    Path(ellipseIn: glowRect),
                                    with: .radialGradient(
                                        Gradient(colors: [CorosColors.primaryText.opacity(0.55), .clear]),
                                        center: minPt,
                                        startRadius: 1,
                                        endRadius: glowR
                                    )
                                )
                                let dotR: CGFloat = 3.5
                                let dotRect = CGRect(x: minPt.x - dotR, y: minPt.y - dotR, width: dotR * 2, height: dotR * 2)
                                context.fill(Path(ellipseIn: dotRect), with: .color(CorosColors.primaryText))

                                context.fill(
                                    Path(roundedRect: pillRect, cornerRadius: 4),
                                    with: .color(Color.black.opacity(0.86))
                                )
                                context.stroke(
                                    Path(roundedRect: pillRect, cornerRadius: 4),
                                    with: .color(CorosColors.hairline),
                                    lineWidth: 0.6
                                )
                                context.draw(
                                    Text(labelText)
                                        .font(CorosFonts.microAxis)
                                        .foregroundStyle(CorosColors.primaryText.opacity(0.92)),
                                    at: CGPoint(x: pillRect.midX, y: pillRect.midY),
                                    anchor: .center
                                )
                            }
                        }

                        // Scrubbing vertical hairline
                        if let sf = scrubFraction {
                            let sx = sf * w
                            var hair = Path()
                            hair.move(to: CGPoint(x: sx, y: 0))
                            hair.addLine(to: CGPoint(x: sx, y: h))
                            context.stroke(hair, with: .color(CorosColors.primaryText.opacity(0.85)), lineWidth: 1.0)
                        }
                    }

                    // Live scrubbing readout pill
                    if let sf = scrubFraction {
                        let ts = windowStart + Int64(Double(sf) * durSec)
                        let clock = WatchClock.formatHHMM(epochSeconds: ts, tzOffsetMin: tzOffsetMin)
                        let nearHR = nearestHR(to: ts)
                        let nearHRV = nearestHRV(to: ts)

                        HStack(spacing: 6) {
                            Text(clock)
                                .foregroundStyle(CorosColors.primaryText)
                            if let hr = nearHR {
                                Text(String(format: "%.0f BPM", hr))
                                    .foregroundStyle(CorosColors.coral)
                            }
                            if let hrv = nearHRV {
                                Text(String(format: "%.0f MS", hrv))
                                    .foregroundStyle(CorosColors.mint)
                            }
                        }
                        .font(CorosFonts.microAxis)
                        .monospacedDigit()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(
                            Capsule()
                                .fill(Color(hex: 0x0D0F14))
                                .overlay(Capsule().stroke(CorosColors.hairline, lineWidth: 0.6))
                        )
                        .position(
                            x: min(max(82, sf * geo.size.width), geo.size.width - 82),
                            y: 12
                        )
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let f = min(1.0, max(0.0, value.location.x / max(1, geo.size.width)))
                            if scrubFraction == nil { CorosHaptics.light() }
                            scrubFraction = f
                        }
                        .onEnded { _ in
                            scrubFraction = nil
                        }
                )
            }
            .frame(height: 148)

            TimeAxisRulerView(windowStart: windowStart, windowEnd: windowEnd, tzOffsetMin: tzOffsetMin)
        }
    }

    private func nearestHR(to ts: Int64) -> Double? {
        guard !hrSamples.isEmpty else { return nil }
        return hrSamples.min(by: { abs($0.tsUtcEpoch - ts) < abs($1.tsUtcEpoch - ts) })?.hrBpm
    }

    private func nearestHRV(to ts: Int64) -> Double? {
        guard !hrvSamples.isEmpty else { return nil }
        return hrvSamples.min(by: { abs($0.tsUtcEpoch - ts) < abs($1.tsUtcEpoch - ts) })?.hrvMs
    }

    private func smoothCatmullPath(points: [CGPoint]) -> Path {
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
}

// MARK: - Watch-TZ Hardware Time Axis Ruler

private struct TimeAxisRulerView: View {
    let windowStart: Int64
    let windowEnd: Int64
    let tzOffsetMin: Int

    var body: some View {
        let ticks = computeTicks()
        VStack(spacing: 4) {
            Canvas { context, size in
                var base = Path()
                base.move(to: CGPoint(x: 0, y: 0.5))
                base.addLine(to: CGPoint(x: size.width, y: 0.5))
                context.stroke(base, with: .color(Color(hex: 0x262A32)), lineWidth: 0.5)

                let totalMinor = 48
                for i in 0...totalMinor {
                    let x = (CGFloat(i) / CGFloat(totalMinor)) * size.width
                    let isMajor = (i % 16 == 0)
                    var p = Path()
                    p.move(to: CGPoint(x: x, y: 0.5))
                    p.addLine(to: CGPoint(x: x, y: isMajor ? 5.5 : 3.0))
                    context.stroke(
                        p,
                        with: .color(isMajor ? Color(hex: 0x4A505C) : Color(hex: 0x23272F)),
                        lineWidth: 0.6
                    )
                }
            }
            .frame(height: 6)

            HStack {
                ForEach(ticks.indices, id: \.self) { idx in
                    if idx > 0 { Spacer() }
                    Text(ticks[idx])
                        .font(CorosFonts.microAxis)
                        .monospacedDigit()
                        .foregroundStyle(CorosColors.mutedLabel)
                }
            }
        }
    }

    private func computeTicks() -> [String] {
        guard windowEnd > windowStart else { return [] }
        let span = Double(windowEnd - windowStart)
        return [0.0, 0.333, 0.666, 1.0].map { frac in
            let ts = windowStart + Int64((span * frac).rounded())
            return WatchClock.formatHHMM(epochSeconds: ts, tzOffsetMin: tzOffsetMin)
        }
    }
}
