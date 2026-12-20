import Foundation

// MARK: - Running Stop & Pause Microstructure Engine (Section 2.5 + v10_data_audit.md)

/// Deterministic 1-Hz running stop/pause microstructure engine (< 2 ms per run).
///
/// Forensic invariants enforced:
/// 1. Detects BOTH watch-pause timestamp gaps (`dt_rel_sec >= 5`) AND unpaused standing/walking
///    slowdowns (`speed < 1.35 m/s` or single-foot `cadence < 55 rpm`).
/// 2. Clips optical HR cadence-lock spikes to `[40, 200] bpm`.
/// 3. Skips `[-10s..0]` decel and `[0..+15s]` post-pause sensor ramp artifacts when computing
///    pre/post GCT, cadence, and efficiency resets (and `[0..+45s]` post-stop HR ramp for EF).
/// 4. Separates `<=30s` brief traffic stops vs `>30s` walk/recovery breaks vs track interval rests.
/// 5. Handles `0%` GCT/VO on `trail_run` and sprint track workouts cleanly with zero NaNs.
public enum RunningStopMicrostructureEngine: Sendable {

    private static let minHrClipBpm: Double = 40.0
    private static let maxHrClipBpm: Double = 200.0
    private static let slowSpeedThresholdMps: Double = 1.35
    private static let slowCadenceRpmThreshold: Double = 55.0 // single-foot rpm (< 110 spm)
    private static let watchPauseGapSec: Int16 = 5
    private static let mergeJitterGapSec: Int = 3
    private static let minStopDurationSec: Double = 4.0
    private static let briefStopCutoffSec: Double = 30.0
    private static let metersPerMile: Double = 1609.344

    public static func analyze(
        telemetry: Telemetry1HzSeries,
        subSport: SportSubType,
        elapsedSec: Double? = nil
    ) -> RunningStopMicrostructureResult {
        let n = telemetry.count
        guard n >= 10 else {
            return emptyResult(subSport: subSport)
        }

        // Pre-sanitize 1-Hz clipped HR array
        let clippedHr: [Double?] = telemetry.heartRateBpm.map { raw in
            guard let v = raw.finiteOrNil, v >= 30.0 else { return nil }
            return min(maxHrClipBpm, max(minHrClipBpm, v))
        }

        let tRel = telemetry.tRelSec
        let firstT = tRel.first ?? 0
        let lastT = tRel.last ?? 0
        let totalElapsedSec = max(
            elapsedSec.finiteOrNil ?? Double(max(1, lastT - firstT)),
            Double(max(1, lastT - firstT))
        )

        // Step 1: Collect raw pause intervals (both watch-pause gaps & unpaused standing/walking)
        struct RawInterval {
            var startT: Int
            var endT: Int
            var beforeIdx: Int
            var afterIdx: Int
            var hasWatchPause: Bool
        }

        var rawIntervals: [RawInterval] = []
        let activeCutoffEndT = lastT - 5
        let activeCutoffStartT = firstT + 5

        for i in 1..<n {
            let dt = telemetry.dtRelSec[i]
            let prevT = tRel[i - 1]
            let currT = tRel[i]

            if dt >= watchPauseGapSec {
                if prevT >= activeCutoffStartT && prevT <= activeCutoffEndT {
                    rawIntervals.append(RawInterval(
                        startT: prevT,
                        endT: currT,
                        beforeIdx: i - 1,
                        afterIdx: i,
                        hasWatchPause: true
                    ))
                }
                continue
            }

            guard currT >= activeCutoffStartT && currT <= activeCutoffEndT else { continue }

            let spd = telemetry.speedMps[i].finiteOrNil
            let cad = telemetry.cadence[i].finiteOrNil
            let isSlowSpeed = spd.map { $0 < slowSpeedThresholdMps } ?? false
            let isSlowCad = cad.map { $0 < slowCadenceRpmThreshold } ?? false

            if isSlowSpeed || isSlowCad {
                let segStart = max(prevT, currT - max(1, Int(dt)))
                rawIntervals.append(RawInterval(
                    startT: segStart,
                    endT: currT,
                    beforeIdx: max(0, i - 1),
                    afterIdx: min(n - 1, i + 1),
                    hasWatchPause: false
                ))
            }
        }

        // Step 2: Merge contiguous/overlapping intervals separated by <= 3s jitter
        var merged: [RawInterval] = []
        for iv in rawIntervals {
            if var last = merged.last, iv.startT - last.endT <= mergeJitterGapSec {
                last.endT = max(last.endT, iv.endT)
                last.afterIdx = max(last.afterIdx, iv.afterIdx)
                last.hasWatchPause = last.hasWatchPause || iv.hasWatchPause
                merged[merged.count - 1] = last
            } else {
                merged.append(iv)
            }
        }

        // Retain valid stop events >= 4s (and ignore trailing cooldown at final 5s)
        let validStops = merged.filter { iv in
            let dur = Double(iv.endT - iv.startT)
            return dur >= minStopDurationSec && iv.startT < (lastT - 5)
        }

        // Step 3: Build per-stop RunningStopEvent with HRR & pre/post mechanics (skipping 1..15s ramp)
        var events: [RunningStopEvent] = []
        events.reserveCapacity(validStops.count)

        var hrr15Samples: [Double] = []
        var hrr30Samples: [Double] = []
        var gctDeltaSamples: [Double] = []
        var cadDeltaSamples: [Double] = []
        var efDeltaPctSamples: [Double] = []

        for (idx, iv) in validStops.enumerated() {
            let durationSec = Double(iv.endT - iv.startT)
            let kind: StopKind
            if subSport == .trackRun {
                kind = .trackIntervalRest
            } else if durationSec <= briefStopCutoffSec {
                kind = .briefTrafficStop
            } else {
                kind = .walkOrRecoveryBreak
            }

            let distMi: Double? = telemetry.distanceM[iv.beforeIdx].finiteOrNil.map { $0 / metersPerMile }

            // Pre-stop HR: median in [startT - 15, startT]
            let hrPre = medianInTimeWindow(
                tRel: tRel, values: clippedHr, fromT: iv.startT - 15, toT: iv.startT
            ) ?? nearestValidValue(values: clippedHr, around: iv.beforeIdx, maxOffset: 8)

            // Min/resume HR during or immediately after stop
            let hrMinDuring: Double?
            if iv.hasWatchPause {
                // Watch pauses emit no samples mid-pause and may output NaN on sample 0-2 after resume
                let resumeVals = collectInTimeWindow(
                    tRel: tRel, values: clippedHr, fromT: iv.endT, toT: iv.endT + 10
                )
                hrMinDuring = resumeVals.min()
            } else {
                let duringVals = collectInTimeWindow(
                    tRel: tRel, values: clippedHr, fromT: iv.startT, toT: iv.endT + 3
                )
                hrMinDuring = duringVals.min()
            }

            // HRR15 & HRR30
            var hrr15: Double? = nil
            var hrr30: Double? = nil
            if let pre = hrPre {
                if !iv.hasWatchPause {
                    if durationSec >= 15.0,
                       let hr15 = medianInTimeWindow(tRel: tRel, values: clippedHr, fromT: iv.startT + 14, toT: iv.startT + 19) {
                        hrr15 = max(-10.0, pre - hr15)
                    }
                    if durationSec >= 30.0,
                       let hr30 = medianInTimeWindow(tRel: tRel, values: clippedHr, fromT: iv.startT + 29, toT: iv.startT + 34) {
                        hrr30 = max(-10.0, pre - hr30)
                    }
                } else if let minHr = hrMinDuring {
                    let drop = pre - minHr
                    if durationSec >= 11.0 && durationSec <= 24.0 {
                        hrr15 = max(-10.0, drop)
                    }
                    if durationSec >= 21.0 {
                        if durationSec <= 45.0 {
                            hrr30 = max(-10.0, drop)
                        } else {
                            // Fast-phase exponential normalization to 30s equivalent so long 2-min breaks stay comparable
                            let effDur = min(durationSec, 180.0)
                            let scale = (1.0 - exp(-30.0 / 42.0)) / max(1.0 - exp(-effDur / 42.0), 0.1)
                            hrr30 = max(-10.0, drop * scale)
                        }
                    }
                }
            }

            // Pre-stop mechanics window: [-90s .. -10s] (skips [-10s..0] decel)
            let preStats = extractMovingWindowStats(
                telemetry: telemetry,
                clippedHr: clippedHr,
                fromT: iv.startT - 90,
                toT: iv.startT - 10
            )
            // Post-stop mechanics window: [+15s .. +105s] (skips 1-15s sensor ramp artifact!)
            let postMechStats = extractMovingWindowStats(
                telemetry: telemetry,
                clippedHr: clippedHr,
                fromT: iv.endT + 15,
                toT: iv.endT + 105
            )
            // Post-stop EF window: [+45s .. +135s] (skips 45s HR ramp-up transient; fallback to +15..+105s)
            let postEfStats = extractMovingWindowStats(
                telemetry: telemetry,
                clippedHr: clippedHr,
                fromT: iv.endT + 45,
                toT: iv.endT + 135
            )
            let postEf = postEfStats.ef ?? postMechStats.ef

            let event = RunningStopEvent(
                id: idx + 1,
                startRelSec: iv.startT,
                durationSec: durationSec,
                distanceMiAtStop: distMi,
                kind: kind,
                isWatchPause: iv.hasWatchPause,
                hrPreBpm: hrPre,
                hrMinDuringBpm: hrMinDuring,
                hrr15Bpm: hrr15,
                hrr30Bpm: hrr30,
                preGctMs: preStats.gctMs,
                postGctMs: postMechStats.gctMs,
                preCadenceSpm: preStats.cadenceSpm,
                postCadenceSpm: postMechStats.cadenceSpm,
                preEf: preStats.ef,
                postEf: postEf
            )
            events.append(event)

            if let v = hrr15 { hrr15Samples.append(v) }
            if let v = hrr30 { hrr30Samples.append(v) }
            // Aggregate mechanics reset primarily over >30s breaks (or all stops if only brief stops exist)
            if kind == .walkOrRecoveryBreak || (subSport != .trackRun && durationSec >= 15.0) {
                if let preG = preStats.gctMs, let postG = postMechStats.gctMs {
                    gctDeltaSamples.append(postG - preG)
                }
                if let preC = preStats.cadenceSpm, let postC = postMechStats.cadenceSpm {
                    cadDeltaSamples.append(postC - preC)
                }
                if let preE = preStats.ef, let postE = postEf, preE > 1e-6 {
                    efDeltaPctSamples.append(100.0 * (postE - preE) / preE)
                }
            }
        }

        // Step 4: Continuous bout segmentation & within-bout EF decoupling (excluding pauses & 45s ramps)
        var boutIntervals: [(startT: Int, endT: Int)] = []
        var cursorT = firstT
        for iv in validStops {
            if iv.startT > cursorT {
                boutIntervals.append((cursorT, iv.startT))
            }
            cursorT = max(cursorT, iv.endT)
        }
        if lastT > cursorT {
            boutIntervals.append((cursorT, lastT))
        }

        var longestBoutSec = 0.0
        var longestBoutMi: Double? = nil
        var weightedDriftNum = 0.0
        var weightedDriftDen = 0.0

        for (bIdx, bout) in boutIntervals.enumerated() {
            let rawDur = Double(bout.endT - bout.startT)
            if rawDur > longestBoutSec {
                longestBoutSec = rawDur
                if let dStart = distanceAtTime(tRel: tRel, distM: telemetry.distanceM, targetT: bout.startT),
                   let dEnd = distanceAtTime(tRel: tRel, distM: telemetry.distanceM, targetT: bout.endT),
                   dEnd >= dStart {
                    longestBoutMi = (dEnd - dStart) / metersPerMile
                }
            }

            // Steady-state bout decoupling: trim 45s start ramp (after any pause) & 10s end decel
            let trimStart = bIdx == 0 ? (bout.startT + 30) : (bout.startT + 45)
            let trimEnd = bout.endT - 10
            guard trimEnd - trimStart >= 120 else { continue }

            let midT = (trimStart + trimEnd) / 2
            let h1 = extractMovingWindowStats(telemetry: telemetry, clippedHr: clippedHr, fromT: trimStart, toT: midT)
            let h2 = extractMovingWindowStats(telemetry: telemetry, clippedHr: clippedHr, fromT: midT, toT: trimEnd)
            if let ef1 = h1.ef, let ef2 = h2.ef, ef1 > 1e-6 {
                // Positive drift = second-half efficiency dropped (cardiac decoupling)
                let driftPct = 100.0 * (ef1 - ef2) / ef1
                if driftPct.isFinite {
                    let w = Double(trimEnd - trimStart)
                    weightedDriftNum += driftPct * w
                    weightedDriftDen += w
                }
            }
        }

        let withinBoutDriftPct: Double? = weightedDriftDen > 0 ? (weightedDriftNum / weightedDriftDen).finiteOrNil : nil

        // Step 5: Aggregate counts & classify StopFatiguePattern
        let shortCount = events.filter { $0.kind == .briefTrafficStop }.count
        let longCount = events.filter { $0.kind == .walkOrRecoveryBreak }.count
        let trackCount = events.filter { $0.kind == .trackIntervalRest }.count
        let totalStoppedSec = events.reduce(0.0) { $0 + $1.durationSec }
        let stoppedPct = min(100.0, 100.0 * totalStoppedSec / max(totalElapsedSec, 1.0))

        // First meaningful stop (>30s if present, else first stop overall)
        let firstSignificant = events.first(where: { $0.kind == .walkOrRecoveryBreak }) ?? events.first
        let firstStopMin = firstSignificant.map { Double($0.startRelSec - firstT) / 60.0 }
        let firstStopMi = firstSignificant?.distanceMiAtStop

        let meanHrr15 = mean(hrr15Samples)
        let meanHrr30 = mean(hrr30Samples)
        let meanGctDelta = mean(gctDeltaSamples)
        let meanCadDelta = mean(cadDeltaSamples)
        let meanEfDeltaPct = mean(efDeltaPctSamples)

        // Overall first-quarter vs last-quarter GCT drift (when GCT is available)
        let overallGctDrift = computeOverallGctDriftPct(telemetry: telemetry)

        let pattern = classifyPattern(
            subSport: subSport,
            shortCount: shortCount,
            longCount: longCount,
            trackCount: trackCount,
            stoppedPct: stoppedPct,
            meanHrr30: meanHrr30,
            meanGctDelta: meanGctDelta,
            meanEfDeltaPct: meanEfDeltaPct,
            withinBoutDriftPct: withinBoutDriftPct,
            overallGctDriftPct: overallGctDrift
        )

        let takeaway = buildCoachTakeaway(
            pattern: pattern,
            shortCount: shortCount,
            longCount: longCount,
            trackCount: trackCount,
            totalStoppedSec: totalStoppedSec,
            firstStopMi: firstStopMi,
            meanHrr30: meanHrr30,
            meanGctDelta: meanGctDelta,
            meanEfDeltaPct: meanEfDeltaPct,
            withinBoutDriftPct: withinBoutDriftPct
        )

        return RunningStopMicrostructureResult(
            events: events,
            shortStopCount: shortCount,
            longBreakCount: longCount,
            trackRestCount: trackCount,
            totalStoppedSec: totalStoppedSec,
            stoppedPctOfElapsed: stoppedPct,
            firstStopElapsedMin: firstStopMin,
            firstStopDistanceMi: firstStopMi,
            meanHrr15Bpm: meanHrr15,
            meanHrr30Bpm: meanHrr30,
            meanPostStopGctDeltaMs: meanGctDelta,
            meanPostStopCadenceDeltaSpm: meanCadDelta,
            meanPostStopEfDeltaPct: meanEfDeltaPct,
            withinBoutEfDriftPct: withinBoutDriftPct,
            longestContinuousBoutMin: longestBoutSec > 0 ? (longestBoutSec / 60.0) : nil,
            longestContinuousBoutMi: longestBoutMi,
            fatigueClassification: pattern,
            coachTakeaway: takeaway
        )
    }

    // MARK: - Classification & Plain-English Takeaway (Zero Banned Slop Tokens)

    private static func classifyPattern(
        subSport: SportSubType,
        shortCount: Int,
        longCount: Int,
        trackCount: Int,
        stoppedPct: Double,
        meanHrr30: Double?,
        meanGctDelta: Double?,
        meanEfDeltaPct: Double?,
        withinBoutDriftPct: Double?,
        overallGctDriftPct: Double?
    ) -> StopFatiguePattern {
        if subSport == .trackRun && trackCount > 0 {
            return .trackIntervalStructure
        }
        if shortCount == 0 && longCount == 0 {
            return .continuousClean
        }
        if longCount == 0 && shortCount > 0 {
            return .tacticalTrafficOnly
        }

        // Has >30s walk/recovery breaks: differentiate mechanical fade vs cardio ceiling vs productive reset
        let hrrStrong = (meanHrr30 ?? 14.0) >= 12.0
        let hrrBlunted = (meanHrr30 ?? 15.0) < 10.0

        if let gctD = meanGctDelta, gctD >= 2.5 {
            return .peripheralMechanicalFade
        }
        if let gDrift = overallGctDriftPct, gDrift >= 4.0, hrrStrong {
            return .peripheralMechanicalFade
        }
        if hrrBlunted || (withinBoutDriftPct ?? 0.0) >= 7.5 || ((meanEfDeltaPct ?? 0.0) <= -2.0 && stoppedPct >= 25.0) {
            return .centralCardioFatigue
        }
        if let gctD = meanGctDelta, gctD <= -2.5, (meanEfDeltaPct ?? 0.0) >= 2.5 {
            return .neuromuscularReset
        }
        if (meanEfDeltaPct ?? 0.0) >= 4.5 && hrrStrong {
            return .neuromuscularReset
        }
        if stoppedPct >= 35.0 {
            return .centralCardioFatigue
        }
        return .neuromuscularReset
    }

    private static func buildCoachTakeaway(
        pattern: StopFatiguePattern,
        shortCount: Int,
        longCount: Int,
        trackCount: Int,
        totalStoppedSec: Double,
        firstStopMi: Double?,
        meanHrr30: Double?,
        meanGctDelta: Double?,
        meanEfDeltaPct: Double?,
        withinBoutDriftPct: Double?
    ) -> String {
        let stopMin = totalStoppedSec / 60.0
        switch pattern {
        case .continuousClean:
            if let drift = withinBoutDriftPct {
                return String(format: "Continuous run with zero meaningful stops and %.1f%% steady-state pace-to-heart-rate drift.", drift)
            }
            return "Continuous run with zero meaningful stops—clean, uninterrupted aerobic rhythm."
        case .tacticalTrafficOnly:
            return "Only \(shortCount) brief stop\(shortCount == 1 ? "" : "s") (under 30s, \(String(format: "%.1f", stopMin)) min total)—red lights or crossings, not fatigue breaks."
        case .trackIntervalStructure:
            let hrrText = meanHrr30.map { String(format: " Heart rate dropped %.0f bpm in 30s between reps.", $0) } ?? ""
            return "Structured track session with \(trackCount) interval rest\(trackCount == 1 ? "" : "s") (\(String(format: "%.1f", stopMin)) min total).\(hrrText)"
        case .neuromuscularReset:
            var parts: [String] = []
            parts.append("\(longCount) walk break\(longCount == 1 ? "" : "s") (>30s) plus \(shortCount) brief stop\(shortCount == 1 ? "" : "s")")
            if let g = meanGctDelta, g < -1.0 {
                parts.append(String(format: "snapped ground contact %.1f ms quicker after resuming", abs(g)))
            }
            if let ef = meanEfDeltaPct, ef > 1.5 {
                parts.append(String(format: "lifted pace-per-beat efficiency %+.1f%%", ef))
            }
            return parts.joined(separator: " — ") + ". Smart pacing reset that protected leg spring."
        case .centralCardioFatigue:
            let firstTxt = firstStopMi.map { String(format: " starting at mile %.1f", $0) } ?? ""
            let driftTxt = withinBoutDriftPct.map { String(format: " Within-bout heart-rate drift reached %.1f%%.", $0) } ?? ""
            let hrrTxt = meanHrr30.map { String(format: " 30-second heart-rate drop averaged %.0f bpm.", $0) } ?? ""
            return "\(longCount) recovery break\(longCount == 1 ? "" : "s") (>30s)\(firstTxt) pointed to a cardiovascular ceiling.\(driftTxt)\(hrrTxt)"
        case .peripheralMechanicalFade:
            let gctTxt = meanGctDelta.map { String(format: " Ground contact still drifted %+.1f ms after breaks", $0) } ?? " Leg stiffness faded across breaks"
            return "\(longCount) recovery break\(longCount == 1 ? "" : "s") (>30s) pointed to local leg fatigue rather than heart-rate limits.\(gctTxt)."
        }
    }

    // MARK: - Window Helpers

    private struct MovingWindowStats {
        let gctMs: Double?
        let cadenceSpm: Double?
        let ef: Double?
    }

    private static func extractMovingWindowStats(
        telemetry: Telemetry1HzSeries,
        clippedHr: [Double?],
        fromT: Int,
        toT: Int
    ) -> MovingWindowStats {
        guard toT > fromT else { return MovingWindowStats(gctMs: nil, cadenceSpm: nil, ef: nil) }
        let tRel = telemetry.tRelSec
        var gcts: [Double] = []
        var cads: [Double] = []
        var efs: [Double] = []

        let startIdx = lowerBound(tRel, target: fromT)
        var i = startIdx
        while i < tRel.count && tRel[i] <= toT {
            let spd = telemetry.speedMps[i].finiteOrNil
            let cad = telemetry.cadence[i].finiteOrNil
            let isMoving = (spd ?? 0.0) >= 1.5 && (cad ?? 60.0) >= slowCadenceRpmThreshold
            if isMoving {
                if let gct = telemetry.stanceTimeMs[i].finiteOrNil, gct >= 150.0, gct <= 420.0 {
                    gcts.append(gct)
                }
                if let c = cad, c >= slowCadenceRpmThreshold, c <= 120.0 {
                    cads.append(2.0 * c)
                }
                if let hr = clippedHr[i], hr >= 60.0 {
                    let paceSpeed = telemetry.effortPaceMps[i].finiteOrNil ?? spd
                    if let v = paceSpeed, v >= 1.5 {
                        efs.append((v * 60.0) / hr)
                    }
                }
            }
            i += 1
        }

        return MovingWindowStats(
            gctMs: gcts.count >= 5 ? median(gcts) : nil,
            cadenceSpm: cads.count >= 5 ? median(cads) : nil,
            ef: efs.count >= 5 ? median(efs) : nil
        )
    }

    private static func computeOverallGctDriftPct(telemetry: Telemetry1HzSeries) -> Double? {
        var gcts: [Double] = []
        for i in 0..<telemetry.count {
            guard let spd = telemetry.speedMps[i].finiteOrNil, spd >= 1.5,
                  let cad = telemetry.cadence[i].finiteOrNil, cad >= slowCadenceRpmThreshold,
                  let gct = telemetry.stanceTimeMs[i].finiteOrNil, gct >= 150.0, gct <= 420.0 else {
                continue
            }
            gcts.append(gct)
        }
        guard gcts.count >= 60 else { return nil }
        let q = max(1, gcts.count / 4)
        guard let first = mean(Array(gcts.prefix(q))),
              let last = mean(Array(gcts.suffix(q))),
              first > 1e-6 else {
            return nil
        }
        return (100.0 * (last - first) / first).finiteOrNil
    }

    private static func collectInTimeWindow(
        tRel: [Int],
        values: [Double?],
        fromT: Int,
        toT: Int
    ) -> [Double] {
        guard toT >= fromT else { return [] }
        var out: [Double] = []
        var i = lowerBound(tRel, target: fromT)
        while i < tRel.count && tRel[i] <= toT {
            if let v = values[i].finiteOrNil {
                out.append(v)
            }
            i += 1
        }
        return out
    }

    private static func medianInTimeWindow(
        tRel: [Int],
        values: [Double?],
        fromT: Int,
        toT: Int
    ) -> Double? {
        median(collectInTimeWindow(tRel: tRel, values: values, fromT: fromT, toT: toT))
    }

    private static func nearestValidValue(values: [Double?], around idx: Int, maxOffset: Int) -> Double? {
        for off in 0...maxOffset {
            let back = idx - off
            if back >= 0 && back < values.count, let v = values[back].finiteOrNil {
                return v
            }
            let fwd = idx + off
            if off > 0 && fwd >= 0 && fwd < values.count, let v = values[fwd].finiteOrNil {
                return v
            }
        }
        return nil
    }

    private static func distanceAtTime(tRel: [Int], distM: [Double?], targetT: Int) -> Double? {
        let idx = min(tRel.count - 1, lowerBound(tRel, target: targetT))
        return nearestValidValue(values: distM, around: idx, maxOffset: 10)
    }

    private static func lowerBound(_ arr: [Int], target: Int) -> Int {
        var lo = 0
        var hi = arr.count
        while lo < hi {
            let mid = (lo + hi) >> 1
            if arr[mid] < target {
                lo = mid + 1
            } else {
                hi = mid
            }
        }
        return lo
    }

    private static func mean(_ arr: [Double]) -> Double? {
        guard !arr.isEmpty else { return nil }
        return (arr.reduce(0.0, +) / Double(arr.count)).finiteOrNil
    }

    private static func median(_ arr: [Double]) -> Double? {
        guard !arr.isEmpty else { return nil }
        let sorted = arr.sorted()
        let mid = sorted.count / 2
        if sorted.count % 2 == 1 {
            return sorted[mid].finiteOrNil
        }
        return (0.5 * (sorted[mid - 1] + sorted[mid])).finiteOrNil
    }

    private static func emptyResult(subSport: SportSubType) -> RunningStopMicrostructureResult {
        RunningStopMicrostructureResult(
            events: [],
            shortStopCount: 0,
            longBreakCount: 0,
            trackRestCount: 0,
            totalStoppedSec: 0.0,
            stoppedPctOfElapsed: 0.0,
            firstStopElapsedMin: nil,
            firstStopDistanceMi: nil,
            meanHrr15Bpm: nil,
            meanHrr30Bpm: nil,
            meanPostStopGctDeltaMs: nil,
            meanPostStopCadenceDeltaSpm: nil,
            meanPostStopEfDeltaPct: nil,
            withinBoutEfDriftPct: nil,
            longestContinuousBoutMin: nil,
            longestContinuousBoutMi: nil,
            fatigueClassification: subSport == .trackRun ? .trackIntervalStructure : .continuousClean,
            coachTakeaway: "No stops detected in this session."
        )
    }
}
