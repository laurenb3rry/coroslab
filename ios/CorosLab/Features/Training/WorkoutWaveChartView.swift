import SwiftUI
import CorosLabCore

// MARK: - Precomputed Wave Chart Data (Sendable)

struct WaveChartSample: Sendable, Equatable {
    /// Progress fraction 0.0...1.0
    let progress: Double
    let tRelSec: Int
    let hrBpm: Double?
    /// Primary speed/pace channel in m/s (effort pace for trail, speed otherwise)
    let outputMps: Double?
    let gctMs: Double?
    let cadence: Double?
    let tempC: Double?
}

struct WorkoutWaveSeries: Sendable, Equatable {
    let samples: [WaveChartSample]
    let hrMin: Double
    let hrMax: Double
    let outMin: Double
    let outMax: Double
    let totalDurationSec: Int
    let usesEffortPace: Bool

    static func build(
        telemetry: Telemetry1HzSeries?,
        subSport: String,
        targetBins: Int = 96
    ) -> WorkoutWaveSeries {
        guard let t = telemetry, t.count >= 4 else {
            return WorkoutWaveSeries(
                samples: [],
                hrMin: 100, hrMax: 180,
                outMin: 1.0, outMax: 5.0,
                totalDurationSec: 0,
                usesEffortPace: false
            )
        }

        let n = t.count
        let usesEffort = (subSport == "trail_run")
            && t.effortPaceMps.compactMap({ $0.finiteOrNil }).count >= (n / 3)
        let outSource = usesEffort ? t.effortPaceMps : t.speedMps

        let bins = max(20, min(targetBins, n))
        var rawSamples: [WaveChartSample] = []
        rawSamples.reserveCapacity(bins)

        for b in 0..<bins {
            let lo = b * n / bins
            let hi = max(lo + 1, (b + 1) * n / bins)
            let clampedHi = min(n, hi)

            var hrSum = 0.0, hrN = 0
            var outSum = 0.0, outN = 0
            var gctSum = 0.0, gctN = 0
            var cadSum = 0.0, cadN = 0
            var tempSum = 0.0, tempN = 0

            for i in lo..<clampedHi {
                if let h = t.heartRateBpm[i].finiteOrNil, h >= 35.0, h <= 220.0 {
                    hrSum += h; hrN += 1
                }
                if i < outSource.count, let o = outSource[i].finiteOrNil, o > 0.05, o < 35.0 {
                    outSum += o; outN += 1
                }
                if i < t.stanceTimeMs.count, let g = t.stanceTimeMs[i].finiteOrNil, g >= 140.0, g <= 450.0 {
                    gctSum += g; gctN += 1
                }
                if i < t.cadence.count, let c = t.cadence[i].finiteOrNil, c > 0.0 {
                    cadSum += c; cadN += 1
                }
                if i < t.temperatureC.count, let tc = t.temperatureC[i].finiteOrNil {
                    tempSum += tc; tempN += 1
                }
            }

            let midIdx = min(n - 1, (lo + clampedHi) / 2)
            let progress = bins > 1 ? Double(b) / Double(bins - 1) : 0.0

            rawSamples.append(
                WaveChartSample(
                    progress: progress,
                    tRelSec: t.tRelSec[midIdx],
                    hrBpm: hrN > 0 ? (hrSum / Double(hrN)).finiteOrNil : nil,
                    outputMps: outN > 0 ? (outSum / Double(outN)).finiteOrNil : nil,
                    gctMs: gctN > 0 ? (gctSum / Double(gctN)).finiteOrNil : nil,
                    cadence: cadN > 0 ? (cadSum / Double(cadN)).finiteOrNil : nil,
                    tempC: tempN > 0 ? (tempSum / Double(tempN)).finiteOrNil : nil
                )
            )
        }

        // Light 3-point smoothing for clean hardware wave curves
        let smoothed = smoothWave(rawSamples)
        let finiteHrs = smoothed.compactMap(\.hrBpm)
        let finiteOuts = smoothed.compactMap(\.outputMps)

        let hrLo = (finiteHrs.min() ?? 90.0) - 6.0
        let hrHi = (finiteHrs.max() ?? 180.0) + 6.0
        let outLo = max(0.0, (finiteOuts.min() ?? 1.0) * 0.85)
        let outHi = max(outLo + 0.5, (finiteOuts.max() ?? 5.0) * 1.12)

        return WorkoutWaveSeries(
            samples: smoothed,
            hrMin: hrLo,
            hrMax: max(hrLo + 10.0, hrHi),
            outMin: outLo,
            outMax: outHi,
            totalDurationSec: t.tRelSec.last ?? 0,
            usesEffortPace: usesEffort
        )
    }

    private static func smoothWave(_ samples: [WaveChartSample]) -> [WaveChartSample] {
        let n = samples.count
        guard n >= 5 else { return samples }
        return (0..<n).map { i in
            let lo = max(0, i - 1)
            let hi = min(n - 1, i + 1)
            let hrVals = (lo...hi).compactMap { samples[$0].hrBpm }
            let outVals = (lo...hi).compactMap { samples[$0].outputMps }
            let s = samples[i]
            return WaveChartSample(
                progress: s.progress,
                tRelSec: s.tRelSec,
                hrBpm: hrVals.isEmpty ? s.hrBpm : (hrVals.reduce(0, +) / Double(hrVals.count)).finiteOrNil,
                outputMps: outVals.isEmpty ? s.outputMps : (outVals.reduce(0, +) / Double(outVals.count)).finiteOrNil,
                gctMs: s.gctMs,
                cadence: s.cadence,
                tempC: s.tempC
            )
        }
    }
}

// MARK: - WorkoutWaveChartView (Matches 04c_training_single_activity.png Bottom Wave)

/// Scrubbable 1-Hz Heart Rate (coral) & Pace/Speed (silver) wave across 0%..100%
/// with shaded 75–100% final quarter drift callout, plus Bay Swim 0–3m dive-reflex
/// mode and Track Run detected rep splits table.
public struct WorkoutWaveChartView: View {
    enum ChartMode: String, Equatable {
        case fullWave
        case swimDiveReflex
        case trackReps
    }

    let subSport: String
    let wave: WorkoutWaveSeries
    let drift: CardiacDriftCurveResult?
    let baySwim: BaySwimMetricsResult?
    let biomech: RunningBiomechanicsResult?
    let fallbackDecouplingPct: Double?
    let fallbackGctDriftPct: Double?

    @State private var mode: ChartMode = .fullWave
    @State private var scrubFraction: Double? = nil

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Optional sport-specific mode switcher (Bay Swim dive-reflex or Track reps)
            if subSport == "open_water_swim" || subSport == "track_run" {
                modeToggleRow
            }

            // Live scrub readout or subtle inline legend
            if mode == .fullWave {
                scrubOrLegendHeader
                fullWaveCanvas
            } else if mode == .swimDiveReflex {
                diveReflexHeader
                diveReflexCanvas
            } else if mode == .trackReps {
                trackRepsTable
            }
        }
    }

    // MARK: - Mode Toggle Row

    @ViewBuilder
    private var modeToggleRow: some View {
        HStack(spacing: 18) {
            if subSport == "open_water_swim" {
                modeButton(title: "FULL SWIM", target: .fullWave)
                modeButton(title: "0–3M DIVE REFLEX", target: .swimDiveReflex)
            } else if subSport == "track_run" {
                modeButton(title: "WAVE", target: .fullWave)
                modeButton(title: "REPS", target: .trackReps)
            }
            Spacer()
        }
        .padding(.bottom, 2)
    }

    private func modeButton(title: String, target: ChartMode) -> some View {
        let active = (mode == target)
        return Button {
            scrubFraction = nil
            mode = target
        } label: {
            VStack(spacing: 4) {
                Text(title)
                    .font(CorosFonts.microLabel)
                    .tracking(1.0)
                    .foregroundStyle(active ? CorosColors.primaryText : CorosColors.mutedLabel)
                Rectangle()
                    .fill(active ? CorosColors.primaryText : Color.clear)
                    .frame(height: 1.0)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Full Wave Header (Live Scrub Readout or Minimal Legend)

    @ViewBuilder
    private var scrubOrLegendHeader: some View {
        if let frac = scrubFraction, let sample = sampleAt(fraction: frac) {
            HStack(spacing: 12) {
                Text(formatElapsed(sample.tRelSec))
                    .font(CorosFonts.microLabel)
                    .monospacedDigit()
                    .foregroundStyle(CorosColors.primaryText)

                if let hr = sample.hrBpm {
                    Text("\(Int(hr.rounded())) BPM")
                        .font(CorosFonts.microLabel)
                        .monospacedDigit()
                        .foregroundStyle(CorosColors.coral)
                }

                if let speed = sample.outputMps {
                    Text(formatOutputStat(speedMps: speed))
                        .font(CorosFonts.microLabel)
                        .monospacedDigit()
                        .foregroundStyle(CorosColors.secondaryText)
                }

                if let gct = sample.gctMs, subSport == "road_run" || subSport == "track_run" {
                    Text("\(Int(gct.rounded())) MS")
                        .font(CorosFonts.microLabel)
                        .monospacedDigit()
                        .foregroundStyle(CorosColors.mutedLabel)
                } else if let tempF = CorosFormat.fahrenheit(fromCelsius: sample.tempC), subSport == "open_water_swim" {
                    Text(String(format: "%.1f°F", tempF))
                        .font(CorosFonts.microLabel)
                        .monospacedDigit()
                        .foregroundStyle(CorosColors.bayCyan)
                }

                Spacer()
            }
            .frame(height: 16)
        } else {
            HStack(spacing: 14) {
                HStack(spacing: 5) {
                    Capsule().fill(CorosColors.coral).frame(width: 12, height: 2)
                    Text("HR")
                        .font(CorosFonts.microAxis)
                        .tracking(0.8)
                        .foregroundStyle(CorosColors.mutedLabel)
                }
                if !wave.samples.compactMap(\.outputMps).isEmpty {
                    HStack(spacing: 5) {
                        Capsule().fill(CorosColors.secondaryText).frame(width: 12, height: 2)
                        Text(outputChannelLabel)
                            .font(CorosFonts.microAxis)
                            .tracking(0.8)
                            .foregroundStyle(CorosColors.mutedLabel)
                    }
                }
                Spacer()
            }
            .frame(height: 16)
        }
    }

    private var outputChannelLabel: String {
        switch subSport {
        case "road_cycling": return "SPEED"
        case "trail_run": return wave.usesEffortPace ? "EFFORT PACE" : "PACE"
        case "open_water_swim": return "SWIM PACE"
        default: return "PACE"
        }
    }

    // MARK: - Full Wave Canvas (0%..100% + Shaded 75-100% Final Quarter)

    private var fullWaveCanvas: some View {
        GeometryReader { geo in
            let w = geo.size.width
            Canvas { context, size in
                guard size.width > 20, size.height > 40 else { return }

                let chartTop: CGFloat = 6
                let rulerY: CGFloat = size.height - 24
                let chartBottom: CGFloat = rulerY - 6
                let chartHeight = max(20, chartBottom - chartTop)

                // 1. Shaded 75%–100% final quarter drift box (exact 04c styling)
                let q4X = size.width * 0.75
                let q4Rect = CGRect(x: q4X, y: chartTop, width: size.width - q4X, height: rulerY - chartTop)
                let driftBanner = lateQuarterCallout()
                let q4Tint = driftBanner.tintColor

                context.fill(
                    Path(q4Rect),
                    with: .linearGradient(
                        Gradient(stops: [
                            .init(color: q4Tint.opacity(0.16), location: 0.0),
                            .init(color: q4Tint.opacity(0.05), location: 1.0),
                        ]),
                        startPoint: CGPoint(x: q4X, y: chartTop),
                        endPoint: CGPoint(x: q4X, y: rulerY)
                    )
                )

                // Callout text pinned top-right inside Q4 shaded region
                if let calloutText = driftBanner.text {
                    let txt = Text(calloutText)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundColor(driftBanner.textColor)
                    context.draw(txt, at: CGPoint(x: size.width - 6, y: chartTop + 11), anchor: .trailing)
                }

                // 2. Curves: Silver Pace/Speed + Coral 1-Hz HR
                if wave.samples.count >= 2 {
                    let outSpan = max(0.25, wave.outMax - wave.outMin)
                    let hrSpan = max(8.0, wave.hrMax - wave.hrMin)

                    // Silver pace/speed curve
                    let outPoints: [CGPoint] = wave.samples.compactMap { s in
                        guard let v = s.outputMps.finiteOrNil else { return nil }
                        let x = CGFloat(s.progress) * size.width
                        let norm = max(0.0, min(1.0, (v - wave.outMin) / outSpan))
                        let y = chartBottom - CGFloat(norm) * (chartHeight * 0.72) - chartHeight * 0.10
                        guard x.isFinite, y.isFinite else { return nil }
                        return CGPoint(x: x, y: y)
                    }
                    if outPoints.count >= 2 {
                        let outPath = smoothCatmullPath(outPoints)
                        context.stroke(
                            outPath,
                            with: .color(CorosColors.secondaryText.opacity(0.88)),
                            style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)
                        )
                    }

                    // Coral HR curve with subtle glow
                    let hrPoints: [CGPoint] = wave.samples.compactMap { s in
                        guard let h = s.hrBpm.finiteOrNil else { return nil }
                        let x = CGFloat(s.progress) * size.width
                        let norm = max(0.0, min(1.0, (h - wave.hrMin) / hrSpan))
                        let y = chartBottom - CGFloat(norm) * (chartHeight * 0.78) - chartHeight * 0.06
                        guard x.isFinite, y.isFinite else { return nil }
                        return CGPoint(x: x, y: y)
                    }
                    if hrPoints.count >= 2 {
                        let hrPath = smoothCatmullPath(hrPoints)
                        context.stroke(
                            hrPath,
                            with: .color(CorosColors.coral.opacity(0.22)),
                            style: StrokeStyle(lineWidth: 5.0, lineCap: .round, lineJoin: .round)
                        )
                        context.stroke(
                            hrPath,
                            with: .color(CorosColors.coral),
                            style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
                        )
                    }

                    // 3. Scrubbing cursor hairline + dots
                    if let frac = scrubFraction.finiteOrNil {
                        let cx = CGFloat(max(0.0, min(1.0, frac))) * size.width
                        var cursor = Path()
                        cursor.move(to: CGPoint(x: cx, y: chartTop))
                        cursor.addLine(to: CGPoint(x: cx, y: rulerY))
                        context.stroke(cursor, with: .color(Color.white.opacity(0.65)), lineWidth: 0.8)

                        if let s = sampleAt(fraction: frac) {
                            if let h = s.hrBpm.finiteOrNil {
                                let norm = max(0.0, min(1.0, (h - wave.hrMin) / hrSpan))
                                let hy = chartBottom - CGFloat(norm) * (chartHeight * 0.78) - chartHeight * 0.06
                                context.fill(
                                    Path(ellipseIn: CGRect(x: cx - 3.5, y: hy - 3.5, width: 7, height: 7)),
                                    with: .color(CorosColors.coral)
                                )
                                context.stroke(
                                    Path(ellipseIn: CGRect(x: cx - 3.5, y: hy - 3.5, width: 7, height: 7)),
                                    with: .color(.white),
                                    lineWidth: 1.0
                                )
                            }
                            if let o = s.outputMps.finiteOrNil {
                                let norm = max(0.0, min(1.0, (o - wave.outMin) / outSpan))
                                let oy = chartBottom - CGFloat(norm) * (chartHeight * 0.72) - chartHeight * 0.10
                                context.fill(
                                    Path(ellipseIn: CGRect(x: cx - 3.0, y: oy - 3.0, width: 6, height: 6)),
                                    with: .color(.white)
                                )
                            }
                        }
                    }
                } else {
                    let msg = Text("NO 1-HZ TELEMETRY SAMPLES")
                        .font(CorosFonts.microLabel)
                        .foregroundColor(CorosColors.mutedLabel)
                    context.draw(msg, at: CGPoint(x: size.width * 0.5, y: chartTop + chartHeight * 0.5), anchor: .center)
                }

                // 4. Bottom calibration tick ruler (0% .. 25% .. 50% .. 75% .. 100%)
                drawPercentageRuler(in: &context, width: size.width, y: rulerY)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard w > 1 else { return }
                        let f = Double(value.location.x / w)
                        scrubFraction = max(0.0, min(1.0, f.finiteOrNil ?? 0.0))
                    }
                    .onEnded { _ in
                        scrubFraction = nil
                    }
            )
        }
        .frame(height: 118)
    }

    // MARK: - Bay Swim 0–3m Dive-Reflex Trace

    private var diveReflexHeader: some View {
        HStack(spacing: 10) {
            if let delta = baySwim?.hrDelta0To30sTo120To180sBpm.finiteOrNil {
                let sign = delta > 0 ? "+" : ""
                Text(String(format: "%@%.1f BPM DIVE REFLEX (0–30S → 120–180S)", sign, delta))
                    .font(CorosFonts.microLabel)
                    .monospacedDigit()
                    .foregroundStyle(delta < 0 ? CorosColors.bayCyan : CorosColors.secondaryText)
            } else {
                Text("0–180S COLD-WATER IMMERSION HR TRACE")
                    .font(CorosFonts.microLabel)
                    .foregroundStyle(CorosColors.mutedLabel)
            }
            Spacer()
        }
        .frame(height: 16)
    }

    private var diveReflexCanvas: some View {
        Canvas { context, size in
            guard size.width > 20, size.height > 40 else { return }
            let chartTop: CGFloat = 6
            let rulerY: CGFloat = size.height - 24
            let chartBottom: CGFloat = rulerY - 6
            let chartHeight = max(20, chartBottom - chartTop)

            let trace = (baySwim?.onsetTrace0To180s ?? []).filter { $0.hrBpm != nil }
            guard trace.count >= 2 else {
                let msg = Text("INSUFFICIENT 0–180S HR SAMPLES")
                    .font(CorosFonts.microLabel)
                    .foregroundColor(CorosColors.mutedLabel)
                context.draw(msg, at: CGPoint(x: size.width * 0.5, y: chartTop + chartHeight * 0.5), anchor: .center)
                drawDiveRuler(in: &context, width: size.width, y: rulerY)
                return
            }

            // Highlight 0-30s entry and 120-180s trigeminal dive window
            let w0To30 = CGRect(x: 0, y: chartTop, width: size.width * (30.0 / 180.0), height: rulerY - chartTop)
            context.fill(Path(w0To30), with: .color(CorosColors.dormant.opacity(0.32)))

            let x120 = size.width * (120.0 / 180.0)
            let w120To180 = CGRect(x: x120, y: chartTop, width: size.width - x120, height: rulerY - chartTop)
            context.fill(
                Path(w120To180),
                with: .linearGradient(
                    Gradient(colors: [CorosColors.bayCyan.opacity(0.16), CorosColors.bayCyan.opacity(0.04)]),
                    startPoint: CGPoint(x: x120, y: chartTop),
                    endPoint: CGPoint(x: x120, y: rulerY)
                )
            )

            let hrs = trace.compactMap(\.hrBpm)
            let lo = (hrs.min() ?? 70.0) - 5.0
            let hi = max(lo + 10.0, (hrs.max() ?? 140.0) + 5.0)
            let span = hi - lo

            let pts: [CGPoint] = trace.compactMap { s in
                guard let h = s.hrBpm.finiteOrNil else { return nil }
                let x = CGFloat(max(0.0, min(1.0, Double(s.tRelSec) / 180.0))) * size.width
                let norm = max(0.0, min(1.0, (h - lo) / span))
                let y = chartBottom - CGFloat(norm) * (chartHeight * 0.80) - chartHeight * 0.08
                return CGPoint(x: x, y: y)
            }

            if pts.count >= 2 {
                let path = smoothCatmullPath(pts)
                context.stroke(
                    path,
                    with: .color(CorosColors.bayCyan.opacity(0.24)),
                    style: StrokeStyle(lineWidth: 5.0, lineCap: .round, lineJoin: .round)
                )
                context.stroke(
                    path,
                    with: .color(CorosColors.bayCyan),
                    style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round)
                )
            }

            if let delta = baySwim?.hrDelta0To30sTo120To180sBpm.finiteOrNil {
                let sign = delta > 0 ? "+" : ""
                let label = Text(String(format: "%@%.1f BPM", sign, delta))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundColor(delta < 0 ? CorosColors.bayCyan : CorosColors.amber)
                context.draw(label, at: CGPoint(x: size.width - 6, y: chartTop + 11), anchor: .trailing)
            }

            drawDiveRuler(in: &context, width: size.width, y: rulerY)
        }
        .frame(height: 118)
    }

    // MARK: - Track Reps Hairline Table

    @ViewBuilder
    private var trackRepsTable: some View {
        let reps = biomech?.trackReps ?? []
        if reps.isEmpty {
            Text("No contiguous track reps (>=15s at >=5.6 mph) detected.")
                .font(CorosFonts.bodySecondary)
                .foregroundStyle(CorosColors.mutedLabel)
                .padding(.vertical, 12)
        } else {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Text("REP").frame(width: 34, alignment: .leading)
                    Text("DIST").frame(maxWidth: .infinity, alignment: .trailing)
                    Text("PACE").frame(maxWidth: .infinity, alignment: .trailing)
                    Text("GROUND").frame(maxWidth: .infinity, alignment: .trailing)
                    Text("BOUNCE").frame(maxWidth: .infinity, alignment: .trailing)
                }
                .font(CorosFonts.microAxis)
                .tracking(0.8)
                .foregroundStyle(CorosColors.mutedLabel)
                .padding(.bottom, 6)

                HairlineDivider()

                ForEach(reps) { rep in
                    HStack(spacing: 0) {
                        Text(String(format: "%02d", rep.repIndex))
                            .foregroundStyle(CorosColors.mutedLabel)
                            .frame(width: 36, alignment: .leading)

                        Text(CorosFormat.yards(fromMeters: rep.distanceM).map { "\(Int($0.rounded())) YD" } ?? "--")
                            .foregroundStyle(CorosColors.primaryText)
                            .frame(maxWidth: .infinity, alignment: .trailing)

                        Text(CorosFormat.paceMinPerMile(speedMps: rep.meanSpeedMps))
                            .foregroundStyle(CorosColors.primaryText)
                            .frame(maxWidth: .infinity, alignment: .trailing)

                        Text(rep.meanGctMs.map { "\(Int($0.rounded()))MS" } ?? "--")
                            .foregroundStyle(CorosColors.secondaryText)
                            .frame(maxWidth: .infinity, alignment: .trailing)

                        Text(rep.meanKVertMorinS2.map { String(format: "%.0f", $0) } ?? "--")
                            .foregroundStyle(CorosColors.secondaryText)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    .font(CorosFonts.microLabel)
                    .monospacedDigit()
                    .padding(.vertical, 8)

                    HairlineDivider()
                }
            }
        }
    }

    // MARK: - Helpers

    private struct CalloutDescriptor {
        let text: String?
        let textColor: Color
        let tintColor: Color
    }

    private func lateQuarterCallout() -> CalloutDescriptor {
        if let d = drift, d.topographyWarning {
            if let pct = (d.aerobicDecouplingPct ?? fallbackDecouplingPct).finiteOrNil {
                if pct < -5.0 {
                    return CalloutDescriptor(
                        text: "DOWNHILL COASTING",
                        textColor: CorosColors.amber,
                        tintColor: CorosColors.amber
                    )
                }
                let sign = pct > 0 ? "+" : ""
                return CalloutDescriptor(
                    text: String(format: "%@%.1f%% LATE DRIFT", sign, pct),
                    textColor: pct > 5.0 ? CorosColors.coral : CorosColors.amber,
                    tintColor: pct > 5.0 ? CorosColors.coral : CorosColors.amber
                )
            }
            return CalloutDescriptor(
                text: "TOPOGRAPHY EFFECT",
                textColor: CorosColors.amber,
                tintColor: CorosColors.amber
            )
        }

        if let pct = (drift?.aerobicDecouplingPct ?? fallbackDecouplingPct).finiteOrNil {
            let sign = pct > 0 ? "+" : ""
            let color: Color = pct > 5.0 ? CorosColors.coral : (pct > 2.0 ? CorosColors.amber : CorosColors.mint)
            return CalloutDescriptor(
                text: String(format: "%@%.1f%% LATE DRIFT", sign, pct),
                textColor: color,
                tintColor: pct > 5.0 ? CorosColors.coral : color
            )
        }

        if let gctDrift = (biomech?.gctDriftPct ?? fallbackGctDriftPct).finiteOrNil {
            let sign = gctDrift > 0 ? "+" : ""
            let color: Color = gctDrift > 4.0 ? CorosColors.coral : CorosColors.secondaryText
            return CalloutDescriptor(
                text: String(format: "%@%.1f%% STRIDE FADE", sign, gctDrift),
                textColor: color,
                tintColor: color
            )
        }

        return CalloutDescriptor(text: nil, textColor: CorosColors.mutedLabel, tintColor: CorosColors.coral)
    }

    private func sampleAt(fraction: Double) -> WaveChartSample? {
        guard !wave.samples.isEmpty else { return nil }
        let idx = Int((max(0.0, min(1.0, fraction)) * Double(wave.samples.count - 1)).rounded())
        return wave.samples[max(0, min(wave.samples.count - 1, idx))]
    }

    private func formatElapsed(_ sec: Int) -> String {
        let clamped = max(0, sec)
        let h = clamped / 3600
        let m = (clamped % 3600) / 60
        let s = clamped % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    private func formatOutputStat(speedMps: Double) -> String {
        if subSport == "road_cycling" {
            let mph = CorosFormat.mph(fromMps: speedMps) ?? 0.0
            return String(format: "%.1f MPH", mph)
        }
        if subSport == "open_water_swim" {
            return "\(CorosFormat.swimPacePer100Yd(speedMps: speedMps)) /100YD"
        }
        return "\(CorosFormat.paceMinPerMile(speedMps: speedMps)) /MI"
    }

    private func drawPercentageRuler(in context: inout GraphicsContext, width: CGFloat, y: CGFloat) {
        var axis = Path()
        axis.move(to: CGPoint(x: 0, y: y))
        axis.addLine(to: CGPoint(x: width, y: y))
        context.stroke(axis, with: .color(CorosColors.dormant), lineWidth: 0.7)

        let totalTicks = 20
        for i in 0...totalTicks {
            let x = width * CGFloat(i) / CGFloat(totalTicks)
            let isMajor = (i % 5 == 0)
            let h: CGFloat = isMajor ? 5.5 : 3.0
            var tick = Path()
            tick.move(to: CGPoint(x: x, y: y - h * 0.4))
            tick.addLine(to: CGPoint(x: x, y: y + h))
            context.stroke(tick, with: .color(isMajor ? CorosColors.mutedLabel : CorosColors.dormant), lineWidth: 0.7)

            if isMajor {
                let pct = i * 5
                let label = Text("\(pct)%")
                    .font(CorosFonts.microAxis)
                    .foregroundColor(CorosColors.mutedLabel)
                let anchor: UnitPoint = (i == 0) ? .leading : (i == totalTicks ? .trailing : .center)
                context.draw(label, at: CGPoint(x: x, y: y + 14), anchor: anchor)
            }
        }
    }

    private func drawDiveRuler(in context: inout GraphicsContext, width: CGFloat, y: CGFloat) {
        var axis = Path()
        axis.move(to: CGPoint(x: 0, y: y))
        axis.addLine(to: CGPoint(x: width, y: y))
        context.stroke(axis, with: .color(CorosColors.dormant), lineWidth: 0.7)

        let marks: [(Double, String)] = [(0, "0S"), (30, "30S"), (60, "60S"), (120, "120S"), (180, "180S")]
        for (sec, title) in marks {
            let x = width * CGFloat(sec / 180.0)
            var tick = Path()
            tick.move(to: CGPoint(x: x, y: y - 2.0))
            tick.addLine(to: CGPoint(x: x, y: y + 5.0))
            context.stroke(tick, with: .color(CorosColors.mutedLabel), lineWidth: 0.7)

            let label = Text(title)
                .font(CorosFonts.microAxis)
                .foregroundColor(CorosColors.mutedLabel)
            let anchor: UnitPoint = sec == 0 ? .leading : (sec == 180 ? .trailing : .center)
            context.draw(label, at: CGPoint(x: x, y: y + 14), anchor: anchor)
        }
    }

    private func smoothCatmullPath(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        if points.count == 2 {
            path.addLine(to: points[1])
            return path
        }
        for i in 1..<points.count {
            let prev = points[i - 1]
            let curr = points[i]
            let mid = CGPoint(x: (prev.x + curr.x) * 0.5, y: (prev.y + curr.y) * 0.5)
            if i == 1 {
                path.addLine(to: mid)
            } else {
                path.addQuadCurve(to: mid, control: prev)
            }
        }
        if let last = points.last {
            path.addLine(to: last)
        }
        return path
    }
}
