import Foundation

// MARK: - Sleep Physics Result Types

public struct NnHrResult: Codable, Sendable, Equatable {
    public let nnHrBpm: Double?
    public let isBelow50Floor: Bool
    public let rawMinHrBpm: Double?
    public let hrMeanBpm: Double?
    public let timeToNadirMin: Double?
    public let timeToNadirPct: Double?
    public let sampleCount: Int
    public let hasOvernightHr: Bool

    public init(
        nnHrBpm: Double?,
        isBelow50Floor: Bool,
        rawMinHrBpm: Double? = nil,
        hrMeanBpm: Double? = nil,
        timeToNadirMin: Double? = nil,
        timeToNadirPct: Double? = nil,
        sampleCount: Int = 0,
        hasOvernightHr: Bool = false
    ) {
        self.nnHrBpm = nnHrBpm.finiteOrNil
        self.isBelow50Floor = isBelow50Floor
        self.rawMinHrBpm = rawMinHrBpm.finiteOrNil
        self.hrMeanBpm = hrMeanBpm.finiteOrNil
        self.timeToNadirMin = timeToNadirMin.finiteOrNil
        self.timeToNadirPct = timeToNadirPct.finiteOrNil
        self.sampleCount = sampleCount
        self.hasOvernightHr = hasOvernightHr
    }
}

public struct OnsetStressResult: Codable, Sendable, Equatable {
    public let mean: Double?
    public let sampleCount: Int
    public let wearMin: Double
    public let usedFallback90m: Bool

    public init(mean: Double?, sampleCount: Int, wearMin: Double, usedFallback90m: Bool) {
        self.mean = mean.finiteOrNil
        self.sampleCount = sampleCount
        self.wearMin = wearMin.isFinite ? wearMin : 0.0
        self.usedFallback90m = usedFallback90m
    }
}

public struct InSleepStressResult: Codable, Sendable, Equatable {
    public let mean: Double?
    public let p90: Double?
    public let sampleCount: Int

    public init(mean: Double?, p90: Double?, sampleCount: Int) {
        self.mean = mean.finiteOrNil
        self.p90 = p90.finiteOrNil
        self.sampleCount = sampleCount
    }
}

public struct DailyHrvPoint: Codable, Sendable, Equatable {
    public let bioDate: String
    public let hasMainSleep: Bool
    public let hrvMeanMs: Double?

    public init(bioDate: String, hasMainSleep: Bool, hrvMeanMs: Double?) {
        self.bioDate = bioDate
        self.hasMainSleep = hasMainSleep
        self.hrvMeanMs = hrvMeanMs.finiteOrNil
    }
}

public struct HrvRollingStats: Codable, Sendable, Equatable {
    public let bioDate: String
    public let hrvZscore28d: Double?
    public let hrvRmssdDiff7d: Double?
    public let rmssdCv7d: Double?
    public let lnRmssd7d: Double?

    public init(
        bioDate: String,
        hrvZscore28d: Double?,
        hrvRmssdDiff7d: Double?,
        rmssdCv7d: Double?,
        lnRmssd7d: Double?
    ) {
        self.bioDate = bioDate
        self.hrvZscore28d = hrvZscore28d.finiteOrNil
        self.hrvRmssdDiff7d = hrvRmssdDiff7d.finiteOrNil
        self.rmssdCv7d = rmssdCv7d.finiteOrNil
        self.lnRmssd7d = lnRmssd7d.finiteOrNil
    }
}

public struct SleepCycleSummary: Codable, Sendable, Equatable {
    public let hasCycles: Bool
    public let completeCycleCount: Int
    public let hasIncompleteFinalCycle: Bool
    public let earlyC1C2DeepMin: Double?
    public let lateC3C5RemMin: Double?
    public let c1DeepLatencyMin: Double?

    public init(
        hasCycles: Bool,
        completeCycleCount: Int,
        hasIncompleteFinalCycle: Bool,
        earlyC1C2DeepMin: Double?,
        lateC3C5RemMin: Double?,
        c1DeepLatencyMin: Double?
    ) {
        self.hasCycles = hasCycles
        self.completeCycleCount = completeCycleCount
        self.hasIncompleteFinalCycle = hasIncompleteFinalCycle
        self.earlyC1C2DeepMin = earlyC1C2DeepMin.finiteOrNil
        self.lateC3C5RemMin = lateC3C5RemMin.finiteOrNil
        self.c1DeepLatencyMin = c1DeepLatencyMin.finiteOrNil
    }
}

public struct DailyTimezoneObservation: Codable, Sendable, Equatable {
    public let bioDate: String
    public let tzOffsetMin: Int?
    public let refUtcEpoch: Int64?

    public init(bioDate: String, tzOffsetMin: Int?, refUtcEpoch: Int64? = nil) {
        self.bioDate = bioDate
        self.tzOffsetMin = tzOffsetMin
        self.refUtcEpoch = refUtcEpoch
    }
}

public struct TravelDetectionResult: Codable, Sendable, Equatable {
    public let bioDate: String
    public let sfExpectedOffsetMin: Int
    public let tzDeltaFromSfHr: Double?
    public let isTravelAway: Bool
    public let isPostReturnWindow: Bool
    public let daysSinceReturn: Int?

    public init(
        bioDate: String,
        sfExpectedOffsetMin: Int,
        tzDeltaFromSfHr: Double?,
        isTravelAway: Bool,
        isPostReturnWindow: Bool,
        daysSinceReturn: Int?
    ) {
        self.bioDate = bioDate
        self.sfExpectedOffsetMin = sfExpectedOffsetMin
        self.tzDeltaFromSfHr = tzDeltaFromSfHr.finiteOrNil
        self.isTravelAway = isTravelAway
        self.isPostReturnWindow = isPostReturnWindow
        self.daysSinceReturn = daysSinceReturn
    }
}

public struct UnifiedOvernightHRMetrics: Sendable, Equatable {
    public let nnHrResult: NnHrResult
    public let hrDipSlopeFirst3h: Double?
    public let lemursNadirBinPct: Double?
    public let hrHrvAntiphaseR: Double?
    public let validHrCount: Int

    public init(
        nnHrResult: NnHrResult,
        hrDipSlopeFirst3h: Double?,
        lemursNadirBinPct: Double?,
        hrHrvAntiphaseR: Double?,
        validHrCount: Int
    ) {
        self.nnHrResult = nnHrResult
        self.hrDipSlopeFirst3h = hrDipSlopeFirst3h.finiteOrNil
        self.lemursNadirBinPct = lemursNadirBinPct.finiteOrNil
        self.hrHrvAntiphaseR = hrHrvAntiphaseR.finiteOrNil
        self.validHrCount = validHrCount
    }
}

// MARK: - SleepPhysicsEngine

/// Pure deterministic sleep chronobiology and autonomic trajectory engine.
/// Matches DuckDB Gold formulas (`sleep_physics.py`, `hr_nadir_kinetics.py`,
/// `ultradian_and_thermo.py`, `v8_sri_and_prewake.py`, `cycles_and_naps.py`,
/// `deep_gating_and_stp.py`, `v8_saturation_and_cv.py`, `travel_jetlag.py`)
/// within `< 1e-3` tolerance with zero third-party dependencies.
public enum SleepPhysicsEngine {

    public static let saturationKinkBpm: Double = 50.0
    public static let defaultSleepTargetMin: Double = 450.0

    // MARK: - Overlap Resolution

    /// Deterministically trims 1-sec COROS stage overlaps matching Apple Health ingestion invariant.
    public static func resolveStagedOverlaps(_ blocks: [SleepStageBlockRecord]) -> [SleepStageBlockRecord] {
        let staged = blocks
            .filter { $0.isStagedBlock && $0.stage.isStaged && $0.endUtcEpoch > $0.startUtcEpoch }
            .sorted { a, b in
                if a.startUtcEpoch != b.startUtcEpoch { return a.startUtcEpoch < b.startUtcEpoch }
                if a.endUtcEpoch != b.endUtcEpoch { return a.endUtcEpoch < b.endUtcEpoch }
                return a.stage.rawValue < b.stage.rawValue
            }

        var resolved: [SleepStageBlockRecord] = []
        resolved.reserveCapacity(staged.count)
        var prevEnd: Int64 = Int64.min

        for blk in staged {
            let s = max(blk.startUtcEpoch, prevEnd)
            let e = blk.endUtcEpoch
            if e > s {
                resolved.append(
                    SleepStageBlockRecord(
                        blockId: blk.blockId,
                        bioDate: blk.bioDate,
                        stage: blk.stage,
                        isStagedBlock: blk.isStagedBlock,
                        isInMainSegment: blk.isInMainSegment,
                        startUtcEpoch: s,
                        endUtcEpoch: e,
                        tzOffsetMin: blk.tzOffsetMin,
                        durationMin: Double(e - s) / 60.0,
                        sourceName: blk.sourceName
                    )
                )
                prevEnd = e
            }
        }
        return resolved
    }

    // MARK: - 1. Nocturnal Nadir HR (`nn_hr_bpm`) & <50 bpm Saturation Floor

    /// Exact port of `hr_nadir_kinetics.py`: centered 5-min rolling median (`min_periods=2`,
    /// fallback 10-min `min_periods=2`, fallback 5-min `min_periods=1`) computed per contiguous
    /// main sleep segment so split-sleep wake gaps are never bridged.
    public static func computeNnHrBpm(
        hrSamples: [IntradayHRSample],
        mainStartUtc: Int64,
        mainEndUtc: Int64,
        mainSegments: [SleepSegmentRecord]? = nil,
        mainSleepPeriodMin: Double? = nil
    ) -> NnHrResult {
        let intervals = resolvedMainIntervals(
            mainStartUtc: mainStartUtc,
            mainEndUtc: mainEndUtc,
            mainSegments: mainSegments
        )
        guard !intervals.isEmpty else {
            return NnHrResult(nnHrBpm: nil, isBelow50Floor: false)
        }

        let sortedHr = hrSamples
            .filter { $0.hrBpm.isFinite }
            .sorted { $0.tsUtcEpoch < $1.tsUtcEpoch }
        guard !sortedHr.isEmpty else {
            return NnHrResult(nnHrBpm: nil, isBelow50Floor: false)
        }

        let periodMin: Double
        if let p = mainSleepPeriodMin.finiteOrNil, p > 0 {
            periodMin = p
        } else {
            periodMin = intervals.reduce(0.0) { $0 + Double($1.1 - $1.0) / 60.0 }
        }
        guard periodMin > 0 else {
            return NnHrResult(nnHrBpm: nil, isBelow50Floor: false)
        }

        struct SegmentHRPoint {
            let ts: Int64
            let hr: Double
            let r5mp2: Double?
            let r10mp2: Double?
            let r5mp1: Double?
            let elapsedSleepMin: Double
            let segIdx: Int
        }

        var allPoints: [SegmentHRPoint] = []
        var elapsedOffsetMin = 0.0
        var spanMinSum = 0.0

        for (segIdx, (sStart, sEnd)) in intervals.enumerated() {
            let segSamples = sliceInclusive(sortedHr, start: sStart, end: sEnd)
            if !segSamples.isEmpty {
                let tsArr = segSamples.map(\.tsUtcEpoch)
                let valArr = segSamples.map(\.hrBpm)
                let r5mp2 = centeredTimeRollingMedian(ts: tsArr, vals: valArr, windowSec: 300, minPeriods: 2)
                let r10mp2 = centeredTimeRollingMedian(ts: tsArr, vals: valArr, windowSec: 600, minPeriods: 2)
                let r5mp1 = centeredTimeRollingMedian(ts: tsArr, vals: valArr, windowSec: 300, minPeriods: 1)

                if segSamples.count >= 2 {
                    spanMinSum += Double(tsArr[tsArr.count - 1] - tsArr[0]) / 60.0
                }

                for i in 0..<segSamples.count {
                    let elapsedInSeg = Double(tsArr[i] - sStart) / 60.0
                    allPoints.append(
                        SegmentHRPoint(
                            ts: tsArr[i],
                            hr: valArr[i],
                            r5mp2: r5mp2[i],
                            r10mp2: r10mp2[i],
                            r5mp1: r5mp1[i],
                            elapsedSleepMin: elapsedOffsetMin + elapsedInSeg,
                            segIdx: segIdx
                        )
                    )
                }
            }
            elapsedOffsetMin += Double(sEnd - sStart) / 60.0
        }

        guard !allPoints.isEmpty else {
            return NnHrResult(nnHrBpm: nil, isBelow50Floor: false)
        }

        allPoints.sort { $0.ts < $1.ts }
        let nSamples = allPoints.count
        let spanMin: Double
        if intervals.count == 1 {
            spanMin = Double(allPoints[nSamples - 1].ts - allPoints[0].ts) / 60.0
        } else {
            spanMin = spanMinSum
        }

        let hasOvernightHr = (nSamples >= 15) && (spanMin >= 0.60 * periodMin)
        guard hasOvernightHr else {
            return NnHrResult(
                nnHrBpm: nil,
                isBelow50Floor: false,
                sampleCount: nSamples,
                hasOvernightHr: false
            )
        }

        var smoothArr: [Double?] = allPoints.map(\.r5mp2)
        if !smoothArr.contains(where: { $0 != nil }) {
            smoothArr = allPoints.map(\.r10mp2)
        }
        if !smoothArr.contains(where: { $0 != nil }) {
            smoothArr = allPoints.map(\.r5mp1)
        }

        let hrArr = allPoints.map(\.hr)
        let rawMin = hrArr.min().finiteOrNil
        let hrMean = mean(hrArr).finiteOrNil

        var minVal = Double.infinity
        var nadirIdx = -1
        for i in 0..<smoothArr.count {
            if let v = smoothArr[i], v < minVal - 1e-9 {
                minVal = v
                nadirIdx = i
            }
        }

        guard nadirIdx >= 0, let nnHr = minVal.finiteOrNil else {
            return NnHrResult(
                nnHrBpm: nil,
                isBelow50Floor: false,
                rawMinHrBpm: rawMin,
                hrMeanBpm: hrMean,
                sampleCount: nSamples,
                hasOvernightHr: true
            )
        }

        let timeToNadirMin = allPoints[nadirIdx].elapsedSleepMin.finiteOrNil
        let timeToNadirPct = timeToNadirMin.map { min(100.0, max(0.0, ($0 / periodMin) * 100.0)) }

        return NnHrResult(
            nnHrBpm: nnHr,
            isBelow50Floor: nnHr < saturationKinkBpm,
            rawMinHrBpm: rawMin,
            hrMeanBpm: hrMean,
            timeToNadirMin: timeToNadirMin,
            timeToNadirPct: timeToNadirPct,
            sampleCount: nSamples,
            hasOvernightHr: true
        )
    }

    // MARK: - 2. First 3-Hour HR Dip Slope (`hr_dip_slope_first_3h`)

    /// Exact OLS slope (`bpm/hr`) over the first 3 hours (`elapsed_sleep_min <= 180.0`)
    /// requiring `>= 10` samples spanning `>= 90.0` min, matching `hr_nadir_kinetics.py`.
    public static func computeHrDipSlopeFirst3h(
        hrSamples: [IntradayHRSample],
        mainStartUtc: Int64,
        mainEndUtc: Int64,
        mainSegments: [SleepSegmentRecord]? = nil
    ) -> Double? {
        let intervals = resolvedMainIntervals(
            mainStartUtc: mainStartUtc,
            mainEndUtc: mainEndUtc,
            mainSegments: mainSegments
        )
        guard !intervals.isEmpty else { return nil }

        let sortedHr = hrSamples
            .filter { $0.hrBpm.isFinite }
            .sorted { $0.tsUtcEpoch < $1.tsUtcEpoch }
        guard !sortedHr.isEmpty else { return nil }

        var elapsedMin: [Double] = []
        var vals: [Double] = []
        var offsetMin = 0.0

        for (sStart, sEnd) in intervals {
            let segSamples = sliceInclusive(sortedHr, start: sStart, end: sEnd)
            for s in segSamples {
                let el = offsetMin + Double(s.tsUtcEpoch - sStart) / 60.0
                if el <= 180.0 {
                    elapsedMin.append(el)
                    vals.append(s.hrBpm)
                }
            }
            offsetMin += Double(sEnd - sStart) / 60.0
        }

        guard elapsedMin.count >= 10 else { return nil }
        guard let minEl = elapsedMin.min(), let maxEl = elapsedMin.max(), (maxEl - minEl) >= 90.0 else {
            return nil
        }

        let xHr = elapsedMin.map { $0 / 60.0 }
        return olsSlope(x: xHr, y: vals).finiteOrNil
    }

    // MARK: - 3. HR-HRV Antiphase Correlation (`hr_hrv_antiphase_r`)

    /// Exact linearly detrended Pearson `r` matching `ultradian_and_thermo.py`:
    /// slices HRV and HR inside main segments, matches nearest HR within `±3.0 min` (`180 s`),
    /// requires `>= 12` valid pairs, linearly detrends both against elapsed sleep minutes.
    public static func computeHrHrvAntiphaseR(
        hrSamples: [IntradayHRSample],
        hrvSamples: [IntradayHRVSample],
        mainStartUtc: Int64,
        mainEndUtc: Int64,
        mainSegments: [SleepSegmentRecord]? = nil
    ) -> Double? {
        let intervals = resolvedMainIntervals(
            mainStartUtc: mainStartUtc,
            mainEndUtc: mainEndUtc,
            mainSegments: mainSegments
        )
        guard !intervals.isEmpty else { return nil }

        let sortedHr = hrSamples
            .filter { $0.hrBpm.isFinite }
            .sorted { $0.tsUtcEpoch < $1.tsUtcEpoch }
        let sortedHrv = hrvSamples
            .filter { $0.hrvMs.isFinite }
            .sorted { $0.tsUtcEpoch < $1.tsUtcEpoch }
        guard !sortedHr.isEmpty, !sortedHrv.isEmpty else { return nil }

        var hrvTs: [Int64] = []
        var hrvVals: [Double] = []
        var hrvEl: [Double] = []
        var hrTs: [Int64] = []
        var hrVals: [Double] = []

        var elOffset = 0.0
        for (sStart, sEnd) in intervals {
            let vSlice = sliceInclusive(sortedHrv, start: sStart, end: sEnd)
            for v in vSlice {
                hrvTs.append(v.tsUtcEpoch)
                hrvVals.append(v.hrvMs)
                hrvEl.append(elOffset + Double(v.tsUtcEpoch - sStart) / 60.0)
            }
            let hSlice = sliceInclusive(sortedHr, start: sStart, end: sEnd)
            for h in hSlice {
                hrTs.append(h.tsUtcEpoch)
                hrVals.append(h.hrBpm)
            }
            elOffset += Double(sEnd - sStart) / 60.0
        }

        guard !hrvTs.isEmpty, !hrTs.isEmpty else { return nil }

        let tolSec: Int64 = 180 // ±3.0 min matching ultradian_and_thermo.py
        var pairedT: [Double] = []
        var pairedV: [Double] = []
        var pairedH: [Double] = []

        for i in 0..<hrvTs.count {
            let t = hrvTs[i]
            let idx = lowerBound(hrTs, target: t)
            var bestDt = tolSec + 1
            var bestHr: Double? = nil
            for cand in [idx - 1, idx] {
                if cand >= 0 && cand < hrTs.count {
                    let dt = abs(hrTs[cand] - t)
                    if dt < bestDt {
                        bestDt = dt
                        bestHr = hrVals[cand]
                    }
                }
            }
            if bestDt <= tolSec, let matched = bestHr {
                pairedT.append(hrvEl[i])
                pairedV.append(hrvVals[i])
                pairedH.append(matched)
            }
        }

        guard pairedT.count >= 12 else { return nil }

        let vDet = linearDetrend(t: pairedT, y: pairedV)
        let hDet = linearDetrend(t: pairedT, y: pairedH)
        guard let vSd = standardDeviation(vDet, ddof: 0), vSd > 1e-9,
              let hSd = standardDeviation(hDet, ddof: 0), hSd > 1e-9 else {
            return nil
        }

        return pearsonR(vDet, hDet).finiteOrNil
    }

    // MARK: - 4. LEMURS Normalized 24-Bin HR Nadir (`lemurs_nadir_bin_pct`)

    /// Exact port of `v8_sri_and_prewake.py`:
    /// 5-sample centered rolling median (`min_periods=1`) -> 1D Gaussian smooth (`sigma=1.0`, `mode=nearest`)
    /// -> within-night z-score -> interpolate onto 24 normalized progress bins `(b+0.5)/24` -> argmin bin %.
    public static func computeLemursNadirBinPct(
        hrSamples: [IntradayHRSample],
        mainStartUtc: Int64,
        mainEndUtc: Int64
    ) -> Double? {
        let durSec = Double(mainEndUtc - mainStartUtc)
        guard durSec > 0 else { return nil }

        let inWindowAll = hrSamples
            .filter { $0.hrBpm.isFinite && $0.tsUtcEpoch >= mainStartUtc && $0.tsUtcEpoch <= mainEndUtc }
            .sorted { $0.tsUtcEpoch < $1.tsUtcEpoch }

        let inWindowOvernight = inWindowAll.filter { $0.context == .overnightSleep }
        let selected = inWindowOvernight.count >= 20 ? inWindowOvernight : inWindowAll
        guard selected.count >= 20 else { return nil }

        let vals = selected.map(\.hrBpm)
        let ts = selected.map(\.tsUtcEpoch)

        // 5-sample centered rolling median (min_periods = 1)
        let n = vals.count
        var hMed = [Double](repeating: 0.0, count: n)
        for i in 0..<n {
            let lo = max(0, i - 2)
            let hi = min(n - 1, i + 2)
            hMed[i] = median(Array(vals[lo...hi])) ?? vals[i]
        }

        // Gaussian filter 1D (sigma = 1.0, truncate = 4.0 -> radius 4, mode = nearest)
        let hSmooth = gaussianFilter1DNearest(hMed, sigma: 1.0, truncate: 4.0)
        guard let mu = mean(hSmooth), let sd = standardDeviation(hSmooth, ddof: 0), sd > 1e-6 else {
            return nil
        }
        let hz = hSmooth.map { ($0 - mu) / sd }

        // Normalized progress with first-occurrence deduplication (matching np.unique return_index=True)
        var uniqProg: [Double] = []
        var uniqHz: [Double] = []
        uniqProg.reserveCapacity(n)
        uniqHz.reserveCapacity(n)
        for i in 0..<n {
            let p = Double(ts[i] - mainStartUtc) / durSec
            if uniqProg.isEmpty || p > uniqProg[uniqProg.count - 1] {
                uniqProg.append(p)
                uniqHz.append(hz[i])
            }
        }
        guard !uniqProg.isEmpty else { return nil }

        let numBins = 24
        let binCenters = (0..<numBins).map { (Double($0) + 0.5) / Double(numBins) }
        var curve24 = linearInterpolate(xNew: binCenters, xOld: uniqProg, yOld: uniqHz)
        guard let cMu = mean(curve24), let cSd = standardDeviation(curve24, ddof: 0), cSd > 1e-6 else {
            return nil
        }
        curve24 = curve24.map { ($0 - cMu) / cSd }

        var minIdx = 0
        var minVal = curve24[0]
        for i in 1..<numBins {
            if curve24[i] < minVal {
                minVal = curve24[i]
                minIdx = i
            }
        }
        return (binCenters[minIdx] * 100.0).finiteOrNil
    }

    // MARK: - 4b. Unified Overnight HR/HRV Consistency Engine (Single Source of Truth)

    /// Computes exact Gold-parity overnight HR metrics first, then falls back cleanly whenever
    /// valid overnight HR samples (`>= 2`) exist in `[mainStartUtc, mainEndUtc]` (e.g. 10-min COROS
    /// HealthKit streams or post-4 AM partial sleep windows) so `FLOOR BPM`, `Seesaw`, `HR BOTTOM`,
    /// and the plotted HR curve can NEVER contradict each other.
    public static func computeUnifiedOvernightMetrics(
        hrSamples: [IntradayHRSample],
        hrvSamples: [IntradayHRVSample],
        mainStartUtc: Int64,
        mainEndUtc: Int64,
        mainSegments: [SleepSegmentRecord]? = nil
    ) -> UnifiedOvernightHRMetrics {
        guard mainEndUtc > mainStartUtc else {
            return UnifiedOvernightHRMetrics(
                nnHrResult: NnHrResult(nnHrBpm: nil, isBelow50Floor: false),
                hrDipSlopeFirst3h: nil,
                lemursNadirBinPct: nil,
                hrHrvAntiphaseR: nil,
                validHrCount: 0
            )
        }

        let validHR = hrSamples
            .filter {
                $0.hrBpm.isFinite && $0.hrBpm >= 25.0 && $0.hrBpm <= 220.0
                    && $0.tsUtcEpoch >= mainStartUtc && $0.tsUtcEpoch <= mainEndUtc
            }
            .sorted { $0.tsUtcEpoch < $1.tsUtcEpoch }

        let validHRV = hrvSamples
            .filter {
                $0.hrvMs.isFinite && $0.hrvMs > 0.0
                    && $0.tsUtcEpoch >= mainStartUtc && $0.tsUtcEpoch <= mainEndUtc
            }
            .sorted { $0.tsUtcEpoch < $1.tsUtcEpoch }

        var nnRes = computeNnHrBpm(
            hrSamples: validHR,
            mainStartUtc: mainStartUtc,
            mainEndUtc: mainEndUtc,
            mainSegments: mainSegments
        )
        var dipSlope = computeHrDipSlopeFirst3h(
            hrSamples: validHR,
            mainStartUtc: mainStartUtc,
            mainEndUtc: mainEndUtc,
            mainSegments: mainSegments
        )
        var lemursPct = computeLemursNadirBinPct(
            hrSamples: validHR,
            mainStartUtc: mainStartUtc,
            mainEndUtc: mainEndUtc
        )
        var antiphaseR = computeHrHrvAntiphaseR(
            hrSamples: validHR,
            hrvSamples: validHRV,
            mainStartUtc: mainStartUtc,
            mainEndUtc: mainEndUtc,
            mainSegments: mainSegments
        )

        // Single-source fallback whenever the chart has a drawable HR curve (>= 2 valid points)
        if validHR.count >= 2 {
            let durSec = Double(mainEndUtc - mainStartUtc)
            let smoothed: [(ts: Int64, bpm: Double)] = validHR.indices.map { i in
                let lo = max(0, i - 1)
                let hi = min(validHR.count - 1, i + 1)
                var sum = 0.0
                for k in lo...hi { sum += validHR[k].hrBpm }
                return (validHR[i].tsUtcEpoch, sum / Double(hi - lo + 1))
            }

            let minEntry = smoothed.min(by: { $0.bpm < $1.bpm }) ?? smoothed[0]
            let fallbackNadirPct = min(100.0, max(0.0, Double(minEntry.ts - mainStartUtc) / durSec * 100.0))

            if nnRes.nnHrBpm == nil {
                let rawHrs = validHR.map(\.hrBpm)
                let fallbackFloor = minEntry.bpm.finiteOrNil ?? rawHrs.min().finiteOrNil
                if let floor = fallbackFloor {
                    let nadirMin = Double(minEntry.ts - mainStartUtc) / 60.0
                    nnRes = NnHrResult(
                        nnHrBpm: floor,
                        isBelow50Floor: floor < saturationKinkBpm,
                        rawMinHrBpm: rawHrs.min(),
                        hrMeanBpm: mean(rawHrs),
                        timeToNadirMin: nadirMin,
                        timeToNadirPct: fallbackNadirPct,
                        sampleCount: validHR.count,
                        hasOvernightHr: true
                    )
                }
            }

            if lemursPct == nil {
                lemursPct = fallbackNadirPct.finiteOrNil
            }

            if dipSlope == nil {
                let first3h = validHR.filter { Double($0.tsUtcEpoch - mainStartUtc) / 60.0 <= 180.0 }
                if first3h.count >= 4 {
                    let elMin = first3h.map { Double($0.tsUtcEpoch - mainStartUtc) / 60.0 }
                    if let lo = elMin.min(), let hi = elMin.max(), (hi - lo) >= 45.0 {
                        dipSlope = olsSlope(x: elMin.map { $0 / 60.0 }, y: first3h.map(\.hrBpm)).finiteOrNil
                    }
                }
            }

            if antiphaseR == nil && validHRV.count >= 6 {
                // Widened ±6 min (360s) then ±10 min (600s) pairing for 10-min COROS HR + 10-min HRV clocks
                for tolSec in [Int64(360), Int64(600)] {
                    let hrTs = validHR.map(\.tsUtcEpoch)
                    let hrVals = validHR.map(\.hrBpm)
                    var pairedT: [Double] = []
                    var pairedV: [Double] = []
                    var pairedH: [Double] = []

                    for v in validHRV {
                        let t = v.tsUtcEpoch
                        let idx = lowerBound(hrTs, target: t)
                        var bestDt = tolSec + 1
                        var bestHr: Double? = nil
                        for cand in [idx - 1, idx] where cand >= 0 && cand < hrTs.count {
                            let dt = abs(hrTs[cand] - t)
                            if dt < bestDt {
                                bestDt = dt
                                bestHr = hrVals[cand]
                            }
                        }
                        if bestDt <= tolSec, let matched = bestHr {
                            pairedT.append(Double(t - mainStartUtc) / 60.0)
                            pairedV.append(v.hrvMs)
                            pairedH.append(matched)
                        }
                    }

                    if pairedT.count >= 6 {
                        let vDet = linearDetrend(t: pairedT, y: pairedV)
                        let hDet = linearDetrend(t: pairedT, y: pairedH)
                        if let vSd = standardDeviation(vDet, ddof: 0), vSd > 1e-9,
                           let hSd = standardDeviation(hDet, ddof: 0), hSd > 1e-9,
                           let r = pearsonR(vDet, hDet).finiteOrNil {
                            antiphaseR = r
                            break
                        } else if let rRaw = pearsonR(pairedV, pairedH).finiteOrNil {
                            antiphaseR = rRaw
                            break
                        }
                    }
                }
            }
        }

        return UnifiedOvernightHRMetrics(
            nnHrResult: nnRes,
            hrDipSlopeFirst3h: dipSlope,
            lemursNadirBinPct: lemursPct,
            hrHrvAntiphaseR: antiphaseR,
            validHrCount: validHR.count
        )
    }

    // MARK: - 5. Pre-Bed Onset Stress & In-Sleep Stress

    /// Exact port of `sleep_physics.py:675-699`:
    /// Primary `[mainStartUtc - 60m, mainStartUtc)` with `>= 3` samples;
    /// fallback `[mainStartUtc - 90m, mainStartUtc)` with `>= 3` samples; else `nil`.
    public static func computeOnsetStress60m(
        stressSamples: [IntradayStressSample],
        mainStartUtc: Int64
    ) -> OnsetStressResult {
        let sorted = stressSamples
            .filter { $0.stress.isFinite }
            .sorted { $0.tsUtcEpoch < $1.tsUtcEpoch }

        let s60 = mainStartUtc - 3600
        let in60 = sorted.filter { $0.tsUtcEpoch >= s60 && $0.tsUtcEpoch < mainStartUtc }
        if in60.count >= 3 {
            let vals = in60.map(\.stress)
            let span = min(Double(in60[in60.count - 1].tsUtcEpoch - in60[0].tsUtcEpoch) / 60.0 + 5.0, 60.0)
            let wear = min(Double(in60.count) * 5.0, span)
            return OnsetStressResult(mean: mean(vals), sampleCount: in60.count, wearMin: wear, usedFallback90m: false)
        }

        let s90 = mainStartUtc - 5400
        let in90 = sorted.filter { $0.tsUtcEpoch >= s90 && $0.tsUtcEpoch < mainStartUtc }
        if in90.count >= 3 {
            let vals = in90.map(\.stress)
            let span = min(Double(in90[in90.count - 1].tsUtcEpoch - in90[0].tsUtcEpoch) / 60.0 + 5.0, 90.0)
            let wear = min(Double(in90.count) * 5.0, span)
            return OnsetStressResult(mean: mean(vals), sampleCount: in90.count, wearMin: wear, usedFallback90m: true)
        }

        let wear = in90.isEmpty ? 0.0 : min(Double(in90.count) * 5.0, 90.0)
        return OnsetStressResult(mean: nil, sampleCount: in90.count, wearMin: wear, usedFallback90m: false)
    }

    /// Exact port of `sleep_physics.py:700-709`:
    /// Mean and p90 of `intraday_stress` strictly inside ANY main segment `[seg.start, seg.end]`.
    public static func computeInSleepStressMean(
        stressSamples: [IntradayStressSample],
        mainSegments: [SleepSegmentRecord]
    ) -> InSleepStressResult {
        let mains = mainSegments.filter { $0.segmentType == "main" }
        guard !mains.isEmpty else {
            return InSleepStressResult(mean: nil, p90: nil, sampleCount: 0)
        }

        let intervals = mains.map { ($0.startUtcEpoch, $0.endUtcEpoch) }
        var vals: [Double] = []
        for s in stressSamples where s.stress.isFinite {
            if intervals.contains(where: { s.tsUtcEpoch >= $0.0 && s.tsUtcEpoch <= $0.1 }) {
                vals.append(s.stress)
            }
        }
        guard !vals.isEmpty else {
            return InSleepStressResult(mean: nil, p90: nil, sampleCount: 0)
        }
        return InSleepStressResult(
            mean: mean(vals),
            p90: percentile(vals, p: 90.0),
            sampleCount: vals.count
        )
    }

    // MARK: - 6. Strictly Causal HRV Rolling Stats (28d Z, 7d Consecutive RMS Diff, 7d CV)

    /// Computes strictly causal HRV rolling statistics with ZERO gap bridging:
    /// - `hrv_zscore_28d`: strictly prior `[t-28..t-1]` calendar days, `>= 7` prior valid nights
    ///   (or early-archive fallback `i < 28 && count >= 3`, matching `sleep_physics.py:840`), `ddof=1`.
    /// - `hrv_rmssd_diff_7d`: RMS of strictly consecutive 1-calendar-day worn diffs in `[t-6..t]`,
    ///   requiring `>= 2` consecutive worn pairs (matching `v9_banister_twin_and_ml_crash.py:376-396`).
    /// - `rmssd_cv_7d`: `100 * sd(ddof=1) / mean` over `[t-6..t]` requiring `>= 4` worn nights
    ///   (matching `v8_saturation_and_cv.py:316-338`).
    public static func computeHrvRollingStats(dailyHrvSeries: [DailyHrvPoint]) -> [HrvRollingStats] {
        let sorted = dailyHrvSeries.sorted { $0.bioDate < $1.bioDate }
        let dayIndices = sorted.map { parseIsoDayNumber($0.bioDate) }
        let n = sorted.count
        var results: [HrvRollingStats] = []
        results.reserveCapacity(n)

        for i in 0..<n {
            let cur = sorted[i]
            guard let curDay = dayIndices[i], cur.hasMainSleep, let curHrv = cur.hrvMeanMs.finiteOrNil else {
                results.append(
                    HrvRollingStats(
                        bioDate: cur.bioDate,
                        hrvZscore28d: nil,
                        hrvRmssdDiff7d: nil,
                        rmssdCv7d: nil,
                        lnRmssd7d: nil
                    )
                )
                continue
            }

            // 1. Strictly prior 28-day z-score [t-28 .. t-1]
            var prior28: [Double] = []
            for j in 0..<i {
                guard let dj = dayIndices[j] else { continue }
                let delta = curDay - dj
                if delta >= 1 && delta <= 28, sorted[j].hasMainSleep, let v = sorted[j].hrvMeanMs.finiteOrNil {
                    prior28.append(v)
                }
            }
            var z28: Double? = nil
            if prior28.count >= 7 || (i < 28 && prior28.count >= 3) {
                if let mu = mean(prior28), let sd = standardDeviation(prior28, ddof: 1), sd > 1e-6 {
                    z28 = ((curHrv - mu) / sd).finiteOrNil
                }
            }

            // 2. Trailing 7-day window [t-6 .. t] worn points
            var w7Days: [Int] = []
            var w7Vals: [Double] = []
            var w7LnVals: [Double] = []
            for j in 0...i {
                guard let dj = dayIndices[j] else { continue }
                let delta = curDay - dj
                if delta >= 0 && delta <= 6, sorted[j].hasMainSleep, let v = sorted[j].hrvMeanMs.finiteOrNil {
                    w7Days.append(dj)
                    w7Vals.append(v)
                    if v > 0 {
                        w7LnVals.append(log(v))
                    }
                }
            }

            // Strictly consecutive 1-calendar-day diffs (ZERO gap bridging!)
            var consecSqDiffs: [Double] = []
            if w7Days.count >= 2 {
                for k in 1..<w7Days.count {
                    if w7Days[k] - w7Days[k - 1] == 1 {
                        let d = w7Vals[k] - w7Vals[k - 1]
                        consecSqDiffs.append(d * d)
                    }
                }
            }
            let rmssdDiff7d: Double?
            if consecSqDiffs.count >= 2, let mSq = mean(consecSqDiffs) {
                rmssdDiff7d = sqrt(mSq).finiteOrNil
            } else {
                rmssdDiff7d = nil
            }

            // 7-day RMSSD CV (ddof = 1, >= 4 worn nights)
            let cv7d: Double?
            if w7Vals.count >= 4,
               let mu7 = mean(w7Vals), mu7 > 1e-9,
               let sd7 = standardDeviation(w7Vals, ddof: 1) {
                cv7d = (100.0 * sd7 / mu7).finiteOrNil
            } else {
                cv7d = nil
            }

            let ln7d: Double? = w7LnVals.count >= 3 ? mean(w7LnVals).finiteOrNil : nil

            results.append(
                HrvRollingStats(
                    bioDate: cur.bioDate,
                    hrvZscore28d: z28,
                    hrvRmssdDiff7d: rmssdDiff7d,
                    rmssdCv7d: cv7d,
                    lnRmssd7d: ln7d
                )
            )
        }
        return results
    }

    // MARK: - 7. Feinberg/Floyd Cycle Segmentation (`late_c3_c5_rem_min`)

    /// Exact port of `cycles_and_naps.py:segment_night_cycles`.
    /// NREM >= 15 min, REM >= 5 min, merge REM blocks separated by <= 15 min.
    public static func computeLateC3C5RemMin(
        stagedBlocks: [SleepStageBlockRecord],
        hasCompleteStages: Bool = true
    ) -> SleepCycleSummary {
        guard hasCompleteStages else {
            return SleepCycleSummary(
                hasCycles: false,
                completeCycleCount: 0,
                hasIncompleteFinalCycle: false,
                earlyC1C2DeepMin: nil,
                lateC3C5RemMin: nil,
                c1DeepLatencyMin: nil
            )
        }

        let mainStaged = resolveStagedOverlaps(stagedBlocks.filter { $0.isInMainSegment })
        guard !mainStaged.isEmpty else {
            return SleepCycleSummary(
                hasCycles: false,
                completeCycleCount: 0,
                hasIncompleteFinalCycle: false,
                earlyC1C2DeepMin: nil,
                lateC3C5RemMin: nil,
                c1DeepLatencyMin: nil
            )
        }

        let sleepBlocks = mainStaged.filter { $0.stage == .deep || $0.stage == .light || $0.stage == .rem }
        guard let firstSleep = sleepBlocks.first, let lastSleep = sleepBlocks.last else {
            return SleepCycleSummary(
                hasCycles: false,
                completeCycleCount: 0,
                hasIncompleteFinalCycle: false,
                earlyC1C2DeepMin: nil,
                lateC3C5RemMin: nil,
                c1DeepLatencyMin: nil
            )
        }

        let sleepOnset = firstSleep.startUtcEpoch
        let lastSleepEnd = lastSleep.endUtcEpoch

        let deepLatencyMin: Double? = mainStaged
            .first(where: { $0.stage == .deep && $0.startUtcEpoch >= sleepOnset })
            .map { Double($0.startUtcEpoch - sleepOnset) / 60.0 }

        // Step 2: Merge REM blocks separated by <= 15 min (900 s)
        let gapSec: Int64 = 900
        struct RemEpisode {
            var start: Int64
            var end: Int64
            var remMin: Double
        }
        var rawRems: [RemEpisode] = []
        for blk in mainStaged {
            guard blk.stage == .rem, blk.endUtcEpoch > sleepOnset else { continue }
            let sClip = max(blk.startUtcEpoch, sleepOnset)
            let eClip = blk.endUtcEpoch
            let durM = Double(eClip - sClip) / 60.0
            if rawRems.isEmpty {
                rawRems.append(RemEpisode(start: sClip, end: eClip, remMin: durM))
            } else {
                let lastIdx = rawRems.count - 1
                if (sClip - rawRems[lastIdx].end) <= gapSec {
                    rawRems[lastIdx].end = max(rawRems[lastIdx].end, eClip)
                    rawRems[lastIdx].remMin += durM
                } else {
                    rawRems.append(RemEpisode(start: sClip, end: eClip, remMin: durM))
                }
            }
        }

        // Step 3: Eligible REM episodes (>= 5.0 min)
        let eligibleRems = rawRems.filter { $0.remMin >= 5.0 - 1e-6 }

        // Helper for overlap stage minutes in [winStart, winEnd)
        func overlapMinutes(winStart: Int64, winEnd: Int64) -> (deep: Double, light: Double, rem: Double, awake: Double) {
            var deep = 0.0, light = 0.0, rem = 0.0, awake = 0.0
            for blk in mainStaged {
                if blk.endUtcEpoch <= winStart || blk.startUtcEpoch >= winEnd { continue }
                let ov = min(blk.endUtcEpoch, winEnd) - max(blk.startUtcEpoch, winStart)
                if ov > 0 {
                    let m = Double(ov) / 60.0
                    switch blk.stage {
                    case .deep: deep += m
                    case .light: light += m
                    case .rem: rem += m
                    case .awake: awake += m
                    case .inBed, .asleepUnspecified: break
                    }
                }
            }
            return (deep, light, rem, awake)
        }

        // Step 4: Form completed NREM -> REM cycles
        struct CompletedCycle {
            var cycleNum: Int
            var start: Int64
            var end: Int64
            var deep: Double
            var light: Double
            var rem: Double
            var awake: Double
        }

        var completeCycles: [CompletedCycle] = []
        var curStart = sleepOnset

        for ep in eligibleRems {
            if ep.start < curStart { continue }
            let pre = overlapMinutes(winStart: curStart, winEnd: ep.start)
            let nremMin = pre.deep + pre.light
            if nremMin >= 15.0 - 1e-6 {
                let cEnd = ep.end
                let st = overlapMinutes(winStart: curStart, winEnd: cEnd)
                completeCycles.append(
                    CompletedCycle(
                        cycleNum: completeCycles.count + 1,
                        start: curStart,
                        end: cEnd,
                        deep: st.deep,
                        light: st.light,
                        rem: st.rem,
                        awake: st.awake
                    )
                )
                curStart = cEnd
            } else if !completeCycles.isEmpty {
                let lastIdx = completeCycles.count - 1
                completeCycles[lastIdx].end = ep.end
                let st = overlapMinutes(winStart: completeCycles[lastIdx].start, winEnd: ep.end)
                completeCycles[lastIdx].deep = st.deep
                completeCycles[lastIdx].light = st.light
                completeCycles[lastIdx].rem = st.rem
                completeCycles[lastIdx].awake = st.awake
                curStart = ep.end
            }
        }

        // Step 5: Check incomplete final cycle
        var hasIncomplete = false
        if lastSleepEnd > curStart {
            let tail = overlapMinutes(winStart: curStart, winEnd: lastSleepEnd)
            if (tail.deep + tail.light + tail.rem) > 0.0 {
                hasIncomplete = true
            }
        }

        let earlyDeep = completeCycles.filter { $0.cycleNum <= 2 }.reduce(0.0) { $0 + $1.deep }
        let lateRem = completeCycles.filter { $0.cycleNum >= 3 }.reduce(0.0) { $0 + $1.rem }

        return SleepCycleSummary(
            hasCycles: true,
            completeCycleCount: completeCycles.count,
            hasIncompleteFinalCycle: hasIncomplete,
            earlyC1C2DeepMin: earlyDeep.finiteOrNil,
            lateC3C5RemMin: lateRem.finiteOrNil,
            c1DeepLatencyMin: deepLatencyMin.finiteOrNil
        )
    }

    // MARK: - 8. 4x4 Markov Transition Entropy Rate (`markov_entropy_rate`)

    /// Exact port of `deep_gating_and_stp.py:build_stp_table`:
    /// Discretizes staged main-sleep blocks onto a 1-min UTC midpoint grid (`m*60 + 30`),
    /// computes 4x4 transition matrix and $H = -\sum_i \pi_i \sum_j P_{ij} \log_2 P_{ij}$ (`bits/min`).
    public static func computeMarkovEntropyRate(
        stagedBlocks: [SleepStageBlockRecord],
        mainSleepPeriodMin: Double? = nil
    ) -> Double? {
        let mainStaged = resolveStagedOverlaps(stagedBlocks.filter { $0.isInMainSegment })
        guard !mainStaged.isEmpty else { return nil }

        // Optional completeness guard (matching gold_sleep_architecture_ste.has_complete_stages)
        if let period = mainSleepPeriodMin.finiteOrNil, period > 0 {
            let stagedTotalMin = mainStaged.reduce(0.0) { $0 + Double($1.endUtcEpoch - $1.startUtcEpoch) / 60.0 }
            if stagedTotalMin < 180.0 || (stagedTotalMin / period) < 0.85 {
                return nil
            }
        }

        guard let minStart = mainStaged.map(\.startUtcEpoch).min(),
              let maxEnd = mainStaged.map(\.endUtcEpoch).max() else {
            return nil
        }

        let minGrid = floorDiv(minStart, 60)
        let maxGrid = floorDiv(maxEnd + 59, 60)
        let nGrid = Int(maxGrid - minGrid)
        guard nGrid > 1 else { return nil }

        var midpoints = [Int64](repeating: 0, count: nGrid)
        for idx in 0..<nGrid {
            midpoints[idx] = (minGrid + Int64(idx)) * 60 + 30
        }

        var labels = [Int](repeating: -1, count: nGrid)
        for blk in mainStaged {
            let stageIdx: Int
            switch blk.stage {
            case .deep: stageIdx = 0
            case .light: stageIdx = 1
            case .rem: stageIdx = 2
            case .awake: stageIdx = 3
            case .inBed, .asleepUnspecified: continue
            }
            let lo = lowerBound(midpoints, target: blk.startUtcEpoch)
            let hi = lowerBound(midpoints, target: blk.endUtcEpoch)
            if hi > lo {
                for k in lo..<hi {
                    labels[k] = stageIdx
                }
            }
        }

        var counts = Array(repeating: Array(repeating: 0, count: 4), count: 4)
        var transitionsN = 0
        for i in 0..<(nGrid - 1) {
            let s = labels[i]
            let d = labels[i + 1]
            if s >= 0 && d >= 0 {
                counts[s][d] += 1
                transitionsN += 1
            }
        }
        guard transitionsN >= 60 else { return nil }

        var rowSums = [Int](repeating: 0, count: 4)
        for i in 0..<4 {
            rowSums[i] = counts[i][0] + counts[i][1] + counts[i][2] + counts[i][3]
        }

        var hRate = 0.0
        for i in 0..<4 {
            let rSum = rowSums[i]
            if rSum <= 0 { continue }
            let pi = Double(rSum) / Double(transitionsN)
            var rowH = 0.0
            for j in 0..<4 {
                if counts[i][j] > 0 {
                    let pij = Double(counts[i][j]) / Double(rSum)
                    rowH -= pij * log2(pij)
                }
            }
            hRate += pi * rowH
        }
        return hRate.finiteOrNil
    }

    // MARK: - 9. Rolling 3-Day Sleep Debt (`sleep_debt_3d_min`)

    /// Exact port of `sleep_physics.py:786-795`:
    /// `debt_1d = targetMin - asleepMin`; sums valid nights in `[t-2, t]` requiring `>= 2` valid nights.
    public static func computeSleepDebt3dMin(
        recentAsleepMin: [Double?],
        targetMin: Double = defaultSleepTargetMin
    ) -> Double? {
        let window = recentAsleepMin.suffix(3).compactMap { $0.finiteOrNil }
        guard window.count >= 2 else { return nil }
        let debt = window.reduce(0.0) { $0 + (targetMin - $1) }
        return debt.finiteOrNil
    }

    // MARK: - 10. DST-Aware Travel & Post-Return Detector (`travel_jetlag.py`)

    /// Detects travel away and 0..7d post-return window using DST-aware `America/Los_Angeles`
    /// comparison, matching `travel_jetlag.py:370-525`.
    public static func detectTravelAndPostReturn(
        bioDate: String,
        tzOffsetMin: Int?,
        refUtcEpoch: Int64? = nil,
        recentTzHistory: [DailyTimezoneObservation]
    ) -> TravelDetectionResult {
        let sfTz = TimeZone(identifier: "America/Los_Angeles") ?? TimeZone(secondsFromGMT: -28800)!

        // Build chronological history including target bioDate
        var byDate: [String: DailyTimezoneObservation] = [:]
        for obs in recentTzHistory {
            byDate[obs.bioDate] = obs
        }
        byDate[bioDate] = DailyTimezoneObservation(
            bioDate: bioDate,
            tzOffsetMin: tzOffsetMin,
            refUtcEpoch: refUtcEpoch
        )

        let sortedDates = byDate.keys.sorted()
        guard let targetIdx = sortedDates.firstIndex(of: bioDate) else {
            let sfExp = expectedSfOffsetMin(bioDate: bioDate, refUtcEpoch: refUtcEpoch, sfTz: sfTz)
            return TravelDetectionResult(
                bioDate: bioDate,
                sfExpectedOffsetMin: sfExp,
                tzDeltaFromSfHr: tzOffsetMin.map { Double($0 - sfExp) / 60.0 },
                isTravelAway: false,
                isPostReturnWindow: false,
                daysSinceReturn: nil
            )
        }

        // Fill contiguous calendar spine from min to max observed date
        guard let firstDay = parseIsoDayNumber(sortedDates[0]),
              let lastDay = parseIsoDayNumber(sortedDates[sortedDates.count - 1]) else {
            let sfExp = expectedSfOffsetMin(bioDate: bioDate, refUtcEpoch: refUtcEpoch, sfTz: sfTz)
            let isAway = tzOffsetMin.map { $0 != sfExp } ?? false
            return TravelDetectionResult(
                bioDate: bioDate,
                sfExpectedOffsetMin: sfExp,
                tzDeltaFromSfHr: tzOffsetMin.map { Double($0 - sfExp) / 60.0 },
                isTravelAway: isAway,
                isPostReturnWindow: false,
                daysSinceReturn: nil
            )
        }

        struct SpineRow {
            let dayNum: Int
            let bioDate: String
            let obsTz: Int?
            let sfExp: Int
            let deltaHr: Double?
            let isAwayObs: Bool
        }

        var spine: [SpineRow] = []
        spine.reserveCapacity(max(1, lastDay - firstDay + 1))
        var targetSpineIdx = 0

        for dNum in firstDay...lastDay {
            let dStr = formatIsoDayNumber(dNum)
            let obs = byDate[dStr]
            let sfExp = expectedSfOffsetMin(bioDate: dStr, refUtcEpoch: obs?.refUtcEpoch, sfTz: sfTz)
            let deltaHr = obs?.tzOffsetMin.map { Double($0 - sfExp) / 60.0 }
            let isAway = obs?.tzOffsetMin.map { $0 != sfExp } ?? false
            if dStr == bioDate {
                targetSpineIdx = spine.count
            }
            spine.append(
                SpineRow(
                    dayNum: dNum,
                    bioDate: dStr,
                    obsTz: obs?.tzOffsetMin,
                    sfExp: sfExp,
                    deltaHr: deltaHr,
                    isAwayObs: isAway
                )
            )
        }
        _ = targetIdx

        // Group contiguous away days into trips, bridging <= 2 unobserved days in same travel region
        let awayIndices = spine.indices.filter { spine[$0].isAwayObs }
        var tripSpans: [(Int, Int)] = []
        if !awayIndices.isEmpty {
            var curStart = awayIndices[0]
            var curEnd = awayIndices[0]
            for idx in awayIndices.dropFirst() {
                let gapDays = idx - curEnd - 1
                if gapDays == 0 {
                    curEnd = idx
                } else if gapDays <= 2 {
                    let midHasObs = ((curEnd + 1)..<idx).contains { spine[$0].obsTz != nil }
                    let dPrev = spine[curEnd].deltaHr ?? 0.0
                    let dNext = spine[idx].deltaHr ?? 0.0
                    let sameSign = (dPrev > 0 && dNext > 0) || (dPrev < 0 && dNext < 0)
                    let sameRegion = sameSign && abs(dPrev - dNext) <= 2.0
                    if !midHasObs && sameRegion {
                        curEnd = idx
                    } else {
                        tripSpans.append((curStart, curEnd))
                        curStart = idx
                        curEnd = idx
                    }
                } else {
                    tripSpans.append((curStart, curEnd))
                    curStart = idx
                    curEnd = idx
                }
            }
            tripSpans.append((curStart, curEnd))
        }

        var isAwayFlags = [Bool](repeating: false, count: spine.count)
        var isPostReturnFlags = [Bool](repeating: false, count: spine.count)
        var daysSinceReturnArr = [Int?](repeating: nil, count: spine.count)

        for (i0, i1) in tripSpans {
            for idx in i0...i1 {
                isAwayFlags[idx] = true
            }
        }

        for (_, i1) in tripSpans {
            // Find first confirmed SF date after trip end
            var returnIdx: Int? = nil
            if i1 + 1 < spine.count {
                for idx in (i1 + 1)..<spine.count {
                    if let d = spine[idx].deltaHr, abs(d) < 1e-9 {
                        returnIdx = idx
                        break
                    }
                }
            }
            if let rIdx = returnIdx {
                let retDay = spine[rIdx].dayNum
                for idx in (i1 + 1)..<spine.count {
                    let dRet = spine[idx].dayNum - retDay
                    if dRet >= 0 && dRet <= 7 && !isAwayFlags[idx] {
                        isPostReturnFlags[idx] = true
                        daysSinceReturnArr[idx] = dRet
                    } else if dRet > 7 {
                        break
                    }
                }
            }
        }

        let row = spine[targetSpineIdx]
        return TravelDetectionResult(
            bioDate: row.bioDate,
            sfExpectedOffsetMin: row.sfExp,
            tzDeltaFromSfHr: row.deltaHr,
            isTravelAway: isAwayFlags[targetSpineIdx],
            isPostReturnWindow: isPostReturnFlags[targetSpineIdx],
            daysSinceReturn: daysSinceReturnArr[targetSpineIdx]
        )
    }

    // MARK: - Internal Numerical Helpers

    private static func resolvedMainIntervals(
        mainStartUtc: Int64,
        mainEndUtc: Int64,
        mainSegments: [SleepSegmentRecord]?
    ) -> [(Int64, Int64)] {
        if let segs = mainSegments {
            let mains = segs
                .filter { $0.segmentType == "main" && $0.endUtcEpoch > $0.startUtcEpoch }
                .sorted { $0.startUtcEpoch < $1.startUtcEpoch }
            if !mains.isEmpty {
                return mains.map { ($0.startUtcEpoch, $0.endUtcEpoch) }
            }
        }
        guard mainEndUtc > mainStartUtc else { return [] }
        return [(mainStartUtc, mainEndUtc)]
    }

    private static func sliceInclusive(_ samples: [IntradayHRSample], start: Int64, end: Int64) -> [IntradayHRSample] {
        var lo = 0
        var hi = samples.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if samples[mid].tsUtcEpoch < start { lo = mid + 1 } else { hi = mid }
        }
        var out: [IntradayHRSample] = []
        var i = lo
        while i < samples.count && samples[i].tsUtcEpoch <= end {
            out.append(samples[i])
            i += 1
        }
        return out
    }

    private static func sliceInclusive(_ samples: [IntradayHRVSample], start: Int64, end: Int64) -> [IntradayHRVSample] {
        var lo = 0
        var hi = samples.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if samples[mid].tsUtcEpoch < start { lo = mid + 1 } else { hi = mid }
        }
        var out: [IntradayHRVSample] = []
        var i = lo
        while i < samples.count && samples[i].tsUtcEpoch <= end {
            out.append(samples[i])
            i += 1
        }
        return out
    }

    /// Matches pandas `Series.rolling(f"{windowSec}s", center=True, min_periods=minPeriods).median()`
    /// with default `closed="right"` -> `(t - windowSec/2, t + windowSec/2]`.
    private static func centeredTimeRollingMedian(
        ts: [Int64],
        vals: [Double],
        windowSec: Int64,
        minPeriods: Int
    ) -> [Double?] {
        let n = ts.count
        let half = windowSec / 2
        var out = [Double?](repeating: nil, count: n)
        var left = 0
        var right = 0
        for i in 0..<n {
            let loBound = ts[i] - half
            let hiBound = ts[i] + half
            while left < n && ts[left] <= loBound { left += 1 }
            while right < n && ts[right] <= hiBound { right += 1 }
            let cnt = right - left
            if cnt >= minPeriods {
                out[i] = median(Array(vals[left..<right]))
            }
        }
        return out
    }

    private static func lowerBound(_ arr: [Int64], target: Int64) -> Int {
        var lo = 0
        var hi = arr.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if arr[mid] < target { lo = mid + 1 } else { hi = mid }
        }
        return lo
    }

    private static func floorDiv(_ a: Int64, _ b: Int64) -> Int64 {
        let q = a / b
        let r = a % b
        return (r != 0 && ((r < 0) != (b < 0))) ? q - 1 : q
    }

    internal static func mean(_ vals: [Double]) -> Double? {
        guard !vals.isEmpty else { return nil }
        let s = vals.reduce(0.0, +)
        return (s / Double(vals.count)).finiteOrNil
    }

    internal static func median(_ vals: [Double]) -> Double? {
        guard !vals.isEmpty else { return nil }
        let sorted = vals.sorted()
        let m = sorted.count
        if m % 2 == 1 {
            return sorted[m / 2].finiteOrNil
        }
        return (0.5 * (sorted[m / 2 - 1] + sorted[m / 2])).finiteOrNil
    }

    internal static func percentile(_ vals: [Double], p: Double) -> Double? {
        guard !vals.isEmpty else { return nil }
        let sorted = vals.sorted()
        if sorted.count == 1 { return sorted[0].finiteOrNil }
        let pos = (p / 100.0) * Double(sorted.count - 1)
        let lo = Int(floor(pos))
        let hi = Int(ceil(pos))
        let frac = pos - Double(lo)
        return (sorted[lo] * (1.0 - frac) + sorted[hi] * frac).finiteOrNil
    }

    internal static func standardDeviation(_ vals: [Double], ddof: Int) -> Double? {
        guard vals.count > ddof, let mu = mean(vals) else { return nil }
        let ss = vals.reduce(0.0) { $0 + ($1 - mu) * ($1 - mu) }
        return sqrt(ss / Double(vals.count - ddof)).finiteOrNil
    }

    internal static func olsSlope(x: [Double], y: [Double]) -> Double? {
        guard x.count == y.count, x.count >= 2,
              let mx = mean(x), let my = mean(y) else { return nil }
        var num = 0.0
        var den = 0.0
        for i in 0..<x.count {
            let dx = x[i] - mx
            num += dx * (y[i] - my)
            den += dx * dx
        }
        guard den > 1e-12 else { return nil }
        return (num / den).finiteOrNil
    }

    internal static func linearDetrend(t: [Double], y: [Double]) -> [Double] {
        guard t.count == y.count, let my = mean(y) else { return [] }
        guard t.count >= 3, let tSd = standardDeviation(t, ddof: 0), tSd >= 1e-9,
              let mt = mean(t), let slope = olsSlope(x: t, y: y) else {
            return y.map { $0 - my }
        }
        let intercept = my - slope * mt
        return (0..<y.count).map { y[$0] - (slope * t[$0] + intercept) }
    }

    internal static func pearsonR(_ x: [Double], _ y: [Double]) -> Double? {
        guard x.count == y.count, x.count >= 2,
              let mx = mean(x), let my = mean(y) else { return nil }
        var num = 0.0
        var sx = 0.0
        var sy = 0.0
        for i in 0..<x.count {
            let dx = x[i] - mx
            let dy = y[i] - my
            num += dx * dy
            sx += dx * dx
            sy += dy * dy
        }
        let denom = sqrt(sx * sy)
        guard denom > 1e-12 else { return nil }
        return min(1.0, max(-1.0, num / denom)).finiteOrNil
    }

    private static func gaussianFilter1DNearest(_ vals: [Double], sigma: Double, truncate: Double) -> [Double] {
        let radius = Int(truncate * sigma + 0.5)
        var kernel = [Double](repeating: 0.0, count: 2 * radius + 1)
        var kSum = 0.0
        for k in -radius...radius {
            let w = exp(-0.5 * pow(Double(k) / sigma, 2.0))
            kernel[k + radius] = w
            kSum += w
        }
        for i in 0..<kernel.count {
            kernel[i] /= kSum
        }

        let n = vals.count
        var out = [Double](repeating: 0.0, count: n)
        for i in 0..<n {
            var acc = 0.0
            for j in 0..<kernel.count {
                let rawIdx = i + j - radius
                let clampedIdx = min(n - 1, max(0, rawIdx))
                acc += kernel[j] * vals[clampedIdx]
            }
            out[i] = acc
        }
        return out
    }

    private static func linearInterpolate(xNew: [Double], xOld: [Double], yOld: [Double]) -> [Double] {
        guard !xOld.isEmpty, xOld.count == yOld.count else { return [] }
        let m = xOld.count
        return xNew.map { x in
            if x <= xOld[0] { return yOld[0] }
            if x >= xOld[m - 1] { return yOld[m - 1] }
            var lo = 0
            var hi = m - 1
            while lo + 1 < hi {
                let mid = (lo + hi) / 2
                if xOld[mid] <= x { lo = mid } else { hi = mid }
            }
            let denom = xOld[hi] - xOld[lo]
            if denom <= 1e-12 { return yOld[lo] }
            let frac = (x - xOld[lo]) / denom
            return yOld[lo] + frac * (yOld[hi] - yOld[lo])
        }
    }

    private static func expectedSfOffsetMin(bioDate: String, refUtcEpoch: Int64?, sfTz: TimeZone) -> Int {
        if let epoch = refUtcEpoch {
            let dt = Date(timeIntervalSince1970: Double(epoch))
            return sfTz.secondsFromGMT(for: dt) / 60
        }
        let parts = bioDate.split(separator: "-")
        if parts.count == 3, let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]) {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = sfTz
            var comps = DateComponents()
            comps.year = y
            comps.month = m
            comps.day = d
            comps.hour = 12
            comps.minute = 0
            if let dt = cal.date(from: comps) {
                return sfTz.secondsFromGMT(for: dt) / 60
            }
        }
        return -480
    }

    internal static func parseIsoDayNumber(_ isoDate: String) -> Int? {
        let parts = isoDate.split(separator: "-")
        guard parts.count == 3,
              let y = Int(parts[0]),
              let m = Int(parts[1]),
              let d = Int(parts[2]) else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var comps = DateComponents()
        comps.year = y
        comps.month = m
        comps.day = d
        guard let dt = cal.date(from: comps) else { return nil }
        return Int(floor(dt.timeIntervalSince1970 / 86400.0))
    }

    internal static func formatIsoDayNumber(_ dayNum: Int) -> String {
        let dt = Date(timeIntervalSince1970: Double(dayNum) * 86400.0)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let comps = cal.dateComponents([.year, .month, .day], from: dt)
        return String(format: "%04d-%02d-%02d", comps.year ?? 1970, comps.month ?? 1, comps.day ?? 1)
    }
}
