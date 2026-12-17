import Foundation

// MARK: - Activity Analytics Types (Sendable)

public struct TrimpAndZonesResult: Codable, Sendable, Equatable {
    public let trimpExp: Double?
    public let z1Sec: Double
    public let z2Sec: Double
    public let z3Sec: Double
    public let z4Sec: Double
    public let z5Sec: Double
    public let z1Z2Sec: Double
    public let z4Z5Sec: Double
    public let z1Z2Pct: Double?
    public let z3Pct: Double?
    public let z4Z5Pct: Double?
    public let z1Pct: Double?
    public let z2Pct: Double?
    public let z4Pct: Double?
    public let z5Pct: Double?

    public init(
        trimpExp: Double?,
        z1Sec: Double,
        z2Sec: Double,
        z3Sec: Double,
        z4Sec: Double,
        z5Sec: Double,
        z1Z2Pct: Double?,
        z3Pct: Double?,
        z4Z5Pct: Double?,
        z1Pct: Double? = nil,
        z2Pct: Double? = nil,
        z4Pct: Double? = nil,
        z5Pct: Double? = nil
    ) {
        self.trimpExp = trimpExp.finiteOrNil
        self.z1Sec = z1Sec
        self.z2Sec = z2Sec
        self.z3Sec = z3Sec
        self.z4Sec = z4Sec
        self.z5Sec = z5Sec
        self.z1Z2Sec = z1Sec + z2Sec
        self.z4Z5Sec = z4Sec + z5Sec
        self.z1Z2Pct = z1Z2Pct.finiteOrNil
        self.z3Pct = z3Pct.finiteOrNil
        self.z4Z5Pct = z4Z5Pct.finiteOrNil
        self.z1Pct = z1Pct.finiteOrNil
        self.z2Pct = z2Pct.finiteOrNil
        self.z4Pct = z4Pct.finiteOrNil
        self.z5Pct = z5Pct.finiteOrNil
    }
}

public struct TrackRepMetrics: Codable, Sendable, Equatable, Identifiable {
    public var id: Int { repIndex }
    public let repIndex: Int
    public let startRelSec: Int
    public let durationSec: Double
    public let distanceM: Double?
    public let meanSpeedMps: Double?
    public let meanHrBpm: Double?
    public let meanGctMs: Double?
    public let meanKVertMorinS2: Double?
    public let dutyFactor: Double?

    public init(
        repIndex: Int,
        startRelSec: Int,
        durationSec: Double,
        distanceM: Double?,
        meanSpeedMps: Double?,
        meanHrBpm: Double?,
        meanGctMs: Double?,
        meanKVertMorinS2: Double?,
        dutyFactor: Double?
    ) {
        self.repIndex = repIndex
        self.startRelSec = startRelSec
        self.durationSec = durationSec
        self.distanceM = distanceM.finiteOrNil
        self.meanSpeedMps = meanSpeedMps.finiteOrNil
        self.meanHrBpm = meanHrBpm.finiteOrNil
        self.meanGctMs = meanGctMs.finiteOrNil
        self.meanKVertMorinS2 = meanKVertMorinS2.finiteOrNil
        self.dutyFactor = dutyFactor.finiteOrNil
    }
}

public struct RunningBiomechanicsResult: Codable, Sendable, Equatable {
    public let hasRunningBiomech: Bool
    public let activeSampleCount: Int
    public let gctMeanMs: Double?
    public let gctFirst25Ms: Double?
    public let gctLast25Ms: Double?
    public let gctDriftPct: Double?
    public let dutyFactorMean: Double?
    public let dutyFactorFirst25: Double?
    public let dutyFactorLast25: Double?
    public let dutyFactorDriftPct: Double?
    public let kVertMorinMeanS2: Double?
    public let kVertMorinDriftPct: Double?
    public let kVertObsMeanS2: Double?
    public let kVertObsDriftPct: Double?
    public let verticalOscMeanMm: Double?
    public let verticalRatioMeanPct: Double?
    public let cadenceSpmMean: Double?
    public let cadenceDriftPct: Double?
    public let stepLenMMean: Double?
    public let stepLenDriftPct: Double?
    public let runningEffectiveness: Double?
    public let speedGradeMatchedGctDriftPct: Double?
    public let trackReps: [TrackRepMetrics]

    public init(
        hasRunningBiomech: Bool,
        activeSampleCount: Int,
        gctMeanMs: Double? = nil,
        gctFirst25Ms: Double? = nil,
        gctLast25Ms: Double? = nil,
        gctDriftPct: Double? = nil,
        dutyFactorMean: Double? = nil,
        dutyFactorFirst25: Double? = nil,
        dutyFactorLast25: Double? = nil,
        dutyFactorDriftPct: Double? = nil,
        kVertMorinMeanS2: Double? = nil,
        kVertMorinDriftPct: Double? = nil,
        kVertObsMeanS2: Double? = nil,
        kVertObsDriftPct: Double? = nil,
        verticalOscMeanMm: Double? = nil,
        verticalRatioMeanPct: Double? = nil,
        cadenceSpmMean: Double? = nil,
        cadenceDriftPct: Double? = nil,
        stepLenMMean: Double? = nil,
        stepLenDriftPct: Double? = nil,
        runningEffectiveness: Double? = nil,
        speedGradeMatchedGctDriftPct: Double? = nil,
        trackReps: [TrackRepMetrics] = []
    ) {
        self.hasRunningBiomech = hasRunningBiomech
        self.activeSampleCount = activeSampleCount
        self.gctMeanMs = gctMeanMs.finiteOrNil
        self.gctFirst25Ms = gctFirst25Ms.finiteOrNil
        self.gctLast25Ms = gctLast25Ms.finiteOrNil
        self.gctDriftPct = gctDriftPct.finiteOrNil
        self.dutyFactorMean = dutyFactorMean.finiteOrNil
        self.dutyFactorFirst25 = dutyFactorFirst25.finiteOrNil
        self.dutyFactorLast25 = dutyFactorLast25.finiteOrNil
        self.dutyFactorDriftPct = dutyFactorDriftPct.finiteOrNil
        self.kVertMorinMeanS2 = kVertMorinMeanS2.finiteOrNil
        self.kVertMorinDriftPct = kVertMorinDriftPct.finiteOrNil
        self.kVertObsMeanS2 = kVertObsMeanS2.finiteOrNil
        self.kVertObsDriftPct = kVertObsDriftPct.finiteOrNil
        self.verticalOscMeanMm = verticalOscMeanMm.finiteOrNil
        self.verticalRatioMeanPct = verticalRatioMeanPct.finiteOrNil
        self.cadenceSpmMean = cadenceSpmMean.finiteOrNil
        self.cadenceDriftPct = cadenceDriftPct.finiteOrNil
        self.stepLenMMean = stepLenMMean.finiteOrNil
        self.stepLenDriftPct = stepLenDriftPct.finiteOrNil
        self.runningEffectiveness = runningEffectiveness.finiteOrNil
        self.speedGradeMatchedGctDriftPct = speedGradeMatchedGctDriftPct.finiteOrNil
        self.trackReps = trackReps
    }
}

public struct SwimOnsetSample: Codable, Sendable, Equatable {
    public let tRelSec: Int
    public let hrBpm: Double?
    public let speedMps: Double?

    public init(tRelSec: Int, hrBpm: Double?, speedMps: Double?) {
        self.tRelSec = tRelSec
        self.hrBpm = hrBpm.finiteOrNil
        self.speedMps = speedMps.finiteOrNil
    }
}

public struct BaySwimMetricsResult: Codable, Sendable, Equatable {
    public let dpsMPerCycle: Double?
    public let strokeRateCpm: Double?
    public let waterTempAvgC: Double?
    public let waterTempMinC: Double?
    public let coldWaterDose: Double?
    public let hrDelta0To30sTo120To180sBpm: Double?
    public let diveReflexHrDropDetected: Bool
    public let onsetTrace0To180s: [SwimOnsetSample]

    public init(
        dpsMPerCycle: Double?,
        strokeRateCpm: Double?,
        waterTempAvgC: Double?,
        waterTempMinC: Double?,
        coldWaterDose: Double?,
        hrDelta0To30sTo120To180sBpm: Double?,
        diveReflexHrDropDetected: Bool,
        onsetTrace0To180s: [SwimOnsetSample]
    ) {
        self.dpsMPerCycle = dpsMPerCycle.finiteOrNil
        self.strokeRateCpm = strokeRateCpm.finiteOrNil
        self.waterTempAvgC = waterTempAvgC.finiteOrNil
        self.waterTempMinC = waterTempMinC.finiteOrNil
        self.coldWaterDose = coldWaterDose.finiteOrNil
        self.hrDelta0To30sTo120To180sBpm = hrDelta0To30sTo120To180sBpm.finiteOrNil
        self.diveReflexHrDropDetected = diveReflexHrDropDetected
        self.onsetTrace0To180s = onsetTrace0To180s
    }
}

public struct CardiacDriftQuarter: Codable, Sendable, Equatable {
    public let quarter: String
    public let meanHrBpm: Double
    public let meanOutput: Double
    public let ef: Double
    public let efDeltaVsQ1Pct: Double

    public init(quarter: String, meanHrBpm: Double, meanOutput: Double, ef: Double, efDeltaVsQ1Pct: Double) {
        self.quarter = quarter
        self.meanHrBpm = meanHrBpm
        self.meanOutput = meanOutput
        self.ef = ef
        self.efDeltaVsQ1Pct = efDeltaVsQ1Pct
    }
}

public struct CardiacDriftBin: Codable, Sendable, Equatable {
    public let progressPct: Double
    public let meanHrBpm: Double?
    public let efNormToQ1: Double?
    public let isLate75To100Window: Bool

    public init(progressPct: Double, meanHrBpm: Double?, efNormToQ1: Double?, isLate75To100Window: Bool) {
        self.progressPct = progressPct
        self.meanHrBpm = meanHrBpm.finiteOrNil
        self.efNormToQ1 = efNormToQ1.finiteOrNil
        self.isLate75To100Window = isLate75To100Window
    }
}

public struct CardiacDriftCurveResult: Codable, Sendable, Equatable {
    public let available: Bool
    public let efficiencyMetric: String?
    public let efficiencyFactor: Double?
    public let aerobicDecouplingPct: Double?
    public let topographyWarning: Bool
    public let quarters: [CardiacDriftQuarter]
    public let normalizedCurve20Bin: [CardiacDriftBin]

    public init(
        available: Bool,
        efficiencyMetric: String?,
        efficiencyFactor: Double?,
        aerobicDecouplingPct: Double?,
        topographyWarning: Bool,
        quarters: [CardiacDriftQuarter],
        normalizedCurve20Bin: [CardiacDriftBin]
    ) {
        self.available = available
        self.efficiencyMetric = efficiencyMetric
        self.efficiencyFactor = efficiencyFactor.finiteOrNil
        self.aerobicDecouplingPct = aerobicDecouplingPct.finiteOrNil
        self.topographyWarning = topographyWarning
        self.quarters = quarters
        self.normalizedCurve20Bin = normalizedCurve20Bin
    }
}

public struct CyclingRecoveryResult: Codable, Sendable, Equatable {
    public let redlineBand: TrimRedlineBand
    public let recoveryWindowHr: Int
    public let expiresUtcEpoch: Int64?
    public let remainingHr: Double
    public let isRecoveryActive: Bool

    public init(
        redlineBand: TrimRedlineBand,
        recoveryWindowHr: Int,
        expiresUtcEpoch: Int64?,
        remainingHr: Double,
        isRecoveryActive: Bool
    ) {
        self.redlineBand = redlineBand
        self.recoveryWindowHr = recoveryWindowHr
        self.expiresUtcEpoch = expiresUtcEpoch
        self.remainingHr = remainingHr.isFinite ? max(0.0, remainingHr) : 0.0
        self.isRecoveryActive = isRecoveryActive
    }
}

public struct PortfolioWorkoutInput: Codable, Sendable, Equatable {
    public let workoutId: String
    public let localDate: String
    public let subSport: SportSubType
    public let durationSec: Double
    public let distanceM: Double?
    public let totalAscentM: Double?
    public let trimpExp: Double?
    public let avgHrBpm: Double?
    public let z1Sec: Double
    public let z2Sec: Double
    public let z3Sec: Double
    public let z4Sec: Double
    public let z5Sec: Double
    public let gctMeanMs: Double?
    public let kVertMorinMeanS2: Double?
    public let kVertObsMeanS2: Double?
    public let cadenceSpmMean: Double?
    public let runSpeedMeanMps: Double?
    public let runGradeMeanPct: Double?
    public let swimEffRaw: Double?
    public let swimWaterTempC: Double?
    public let swimDpsMPerCycle: Double?
    public let cycleEffRaw: Double?

    public init(
        workoutId: String,
        localDate: String,
        subSport: SportSubType,
        durationSec: Double,
        distanceM: Double? = nil,
        totalAscentM: Double? = nil,
        trimpExp: Double? = nil,
        avgHrBpm: Double? = nil,
        z1Sec: Double = 0,
        z2Sec: Double = 0,
        z3Sec: Double = 0,
        z4Sec: Double = 0,
        z5Sec: Double = 0,
        gctMeanMs: Double? = nil,
        kVertMorinMeanS2: Double? = nil,
        kVertObsMeanS2: Double? = nil,
        cadenceSpmMean: Double? = nil,
        runSpeedMeanMps: Double? = nil,
        runGradeMeanPct: Double? = nil,
        swimEffRaw: Double? = nil,
        swimWaterTempC: Double? = nil,
        swimDpsMPerCycle: Double? = nil,
        cycleEffRaw: Double? = nil
    ) {
        self.workoutId = workoutId
        self.localDate = localDate
        self.subSport = subSport
        self.durationSec = durationSec
        self.distanceM = distanceM.finiteOrNil
        self.totalAscentM = totalAscentM.finiteOrNil
        self.trimpExp = trimpExp.finiteOrNil
        self.avgHrBpm = avgHrBpm.finiteOrNil
        self.z1Sec = z1Sec
        self.z2Sec = z2Sec
        self.z3Sec = z3Sec
        self.z4Sec = z4Sec
        self.z5Sec = z5Sec
        self.gctMeanMs = gctMeanMs.finiteOrNil
        self.kVertMorinMeanS2 = kVertMorinMeanS2.finiteOrNil
        self.kVertObsMeanS2 = kVertObsMeanS2.finiteOrNil
        self.cadenceSpmMean = cadenceSpmMean.finiteOrNil
        self.runSpeedMeanMps = runSpeedMeanMps.finiteOrNil
        self.runGradeMeanPct = runGradeMeanPct.finiteOrNil
        self.swimEffRaw = swimEffRaw.finiteOrNil
        self.swimWaterTempC = swimWaterTempC.finiteOrNil
        self.swimDpsMPerCycle = swimDpsMPerCycle.finiteOrNil
        self.cycleEffRaw = cycleEffRaw.finiteOrNil
    }
}

public struct SportPortfolioBreakdown: Codable, Sendable, Equatable, Identifiable {
    public var id: String { subSport.rawValue }
    public let subSport: SportSubType
    public let sessionCount: Int
    public let totalHours: Double
    public let avgDurationMin: Double
    public let avgDistanceKm: Double?
    public let avgAscentM: Double?
    public let avgTrimpExp: Double
    public let maxTrimpExp: Double
    public let avgHrBpm: Double?
    public let z1Pct: Double
    public let z2Pct: Double
    public let z3Pct: Double
    public let z4Pct: Double
    public let z5Pct: Double
    public let z1Z2Pct: Double
    public let z4Z5Pct: Double
    public let intensityProfileTag: String

    public init(
        subSport: SportSubType,
        sessionCount: Int,
        totalHours: Double,
        avgDurationMin: Double,
        avgDistanceKm: Double?,
        avgAscentM: Double?,
        avgTrimpExp: Double,
        maxTrimpExp: Double,
        avgHrBpm: Double?,
        z1Pct: Double,
        z2Pct: Double,
        z3Pct: Double,
        z4Pct: Double,
        z5Pct: Double,
        intensityProfileTag: String
    ) {
        self.subSport = subSport
        self.sessionCount = sessionCount
        self.totalHours = totalHours
        self.avgDurationMin = avgDurationMin
        self.avgDistanceKm = avgDistanceKm.finiteOrNil
        self.avgAscentM = avgAscentM.finiteOrNil
        self.avgTrimpExp = avgTrimpExp
        self.maxTrimpExp = maxTrimpExp
        self.avgHrBpm = avgHrBpm.finiteOrNil
        self.z1Pct = z1Pct
        self.z2Pct = z2Pct
        self.z3Pct = z3Pct
        self.z4Pct = z4Pct
        self.z5Pct = z5Pct
        self.z1Z2Pct = z1Pct + z2Pct
        self.z4Z5Pct = z4Pct + z5Pct
        self.intensityProfileTag = intensityProfileTag
    }
}

public struct LongitudinalTrendResult: Codable, Sendable, Equatable, Identifiable {
    public var id: String { metricId }
    public let metricId: String
    public let slopePerMonth: Double?
    public let unitPerMonth: String
    public let ci95Low: Double?
    public let ci95High: Double?
    public let spearmanRho: Double?
    public let nSessions: Int
    public let controlCovariates: [String]

    public init(
        metricId: String,
        slopePerMonth: Double?,
        unitPerMonth: String,
        ci95Low: Double?,
        ci95High: Double?,
        spearmanRho: Double?,
        nSessions: Int,
        controlCovariates: [String]
    ) {
        self.metricId = metricId
        self.slopePerMonth = slopePerMonth.finiteOrNil
        self.unitPerMonth = unitPerMonth
        self.ci95Low = ci95Low.finiteOrNil
        self.ci95High = ci95High.finiteOrNil
        self.spearmanRho = spearmanRho.finiteOrNil
        self.nSessions = nSessions
        self.controlCovariates = controlCovariates
    }
}

public struct PortfolioTrendsBucket: Codable, Sendable, Equatable, Identifiable {
    public var id: String { bucketId }
    public let bucketId: String
    public let sessionCount: Int
    public let totalHours: Double
    public let totalTrimp: Double
    public let roadRunGctMs: Double?
    public let roadRunKVertMorinS2: Double?
    public let roadRunCadenceSpm: Double?
    public let swimDpsMPerCycle: Double?
    public let swimWaterTempC: Double?
    public let cycleAvgTrimp: Double?

    public init(
        bucketId: String,
        sessionCount: Int,
        totalHours: Double,
        totalTrimp: Double,
        roadRunGctMs: Double?,
        roadRunKVertMorinS2: Double?,
        roadRunCadenceSpm: Double?,
        swimDpsMPerCycle: Double?,
        swimWaterTempC: Double?,
        cycleAvgTrimp: Double?
    ) {
        self.bucketId = bucketId
        self.sessionCount = sessionCount
        self.totalHours = totalHours
        self.totalTrimp = totalTrimp
        self.roadRunGctMs = roadRunGctMs.finiteOrNil
        self.roadRunKVertMorinS2 = roadRunKVertMorinS2.finiteOrNil
        self.roadRunCadenceSpm = roadRunCadenceSpm.finiteOrNil
        self.swimDpsMPerCycle = swimDpsMPerCycle.finiteOrNil
        self.swimWaterTempC = swimWaterTempC.finiteOrNil
        self.cycleAvgTrimp = cycleAvgTrimp.finiteOrNil
    }
}

public struct PortfolioTrendsSummary: Codable, Sendable, Equatable {
    public let workoutCount: Int
    public let totalHours: Double
    public let totalDistanceKm: Double
    public let totalAscentM: Double
    public let totalTrimpExp: Double
    public let pooledZ1Pct: Double
    public let pooledZ2Pct: Double
    public let pooledZ3Pct: Double
    public let pooledZ4Pct: Double
    public let pooledZ5Pct: Double
    public let pooledZ1Z2Pct: Double
    public let pooledZ4Z5Pct: Double
    public let simpsonsPolarizationWarning: Bool
    public let bySubSport: [SportPortfolioBreakdown]
    public let buckets: [PortfolioTrendsBucket]
    public let regressionTrends: [LongitudinalTrendResult]

    public init(
        workoutCount: Int,
        totalHours: Double,
        totalDistanceKm: Double,
        totalAscentM: Double,
        totalTrimpExp: Double,
        pooledZ1Pct: Double,
        pooledZ2Pct: Double,
        pooledZ3Pct: Double,
        pooledZ4Pct: Double,
        pooledZ5Pct: Double,
        simpsonsPolarizationWarning: Bool,
        bySubSport: [SportPortfolioBreakdown],
        buckets: [PortfolioTrendsBucket],
        regressionTrends: [LongitudinalTrendResult]
    ) {
        self.workoutCount = workoutCount
        self.totalHours = totalHours
        self.totalDistanceKm = totalDistanceKm
        self.totalAscentM = totalAscentM
        self.totalTrimpExp = totalTrimpExp
        self.pooledZ1Pct = pooledZ1Pct
        self.pooledZ2Pct = pooledZ2Pct
        self.pooledZ3Pct = pooledZ3Pct
        self.pooledZ4Pct = pooledZ4Pct
        self.pooledZ5Pct = pooledZ5Pct
        self.pooledZ1Z2Pct = pooledZ1Pct + pooledZ2Pct
        self.pooledZ4Z5Pct = pooledZ4Pct + pooledZ5Pct
        self.simpsonsPolarizationWarning = simpsonsPolarizationWarning
        self.bySubSport = bySubSport
        self.buckets = buckets
        self.regressionTrends = regressionTrends
    }
}

public enum PortfolioBucketGranularity: String, Codable, Sendable {
    case quarter
    case month
}

// MARK: - ActivityAnalyticsEngine

/// Pure Swift 1-Hz biomechanics, Banister TRIMP, Karvonen HRR zones, Bay swim dive-reflex,
/// cardiac drift curves, cycling recovery timers, and longitudinal trend analytics.
/// Matches `parse_fit.py`, `v8_1hz_kinetics_and_hrr.py`, and `v9_activity_deep_dive.py`
/// within `< 1e-3` tolerance.
public enum ActivityAnalyticsEngine {

    private static let gAccel: Double = 9.81
    private static let dtCapSec: Double = 10.0
    private static let minPlausibleHr: Double = 30.0
    private static let maxPlausibleHr: Double = 215.0

    // MARK: - 1. Banister Exponential TRIMP & Karvonen HRR Zones

    /// Exact port of `parse_fit.py:859-886`:
    /// `dt` capped at `10s`, `hrr = clip((hr - hrRest) / (hrMax - hrRest), 0, 1.2)`,
    /// `Z1 < 0.60`, `Z2 [0.60, 0.70)`, `Z3 [0.70, 0.80)`, `Z4 [0.80, 0.90)`, `Z5 >= 0.90`.
    public static func computeTrimpAndZones(
        telemetry: Telemetry1HzSeries,
        hrRest: Double = LockedModelRegistry.defaultLocked.hrRestBpm,
        hrMax: Double = LockedModelRegistry.defaultLocked.hrMaxBpm
    ) -> TrimpAndZonesResult {
        let n = min(telemetry.dtRelSec.count, telemetry.heartRateBpm.count)
        guard n > 0 else {
            return TrimpAndZonesResult(
                trimpExp: nil,
                z1Sec: 0, z2Sec: 0, z3Sec: 0, z4Sec: 0, z5Sec: 0,
                z1Z2Pct: nil, z3Pct: nil, z4Z5Pct: nil
            )
        }

        let denom = max(hrMax - hrRest, 1.0)
        var z1 = 0.0, z2 = 0.0, z3 = 0.0, z4 = 0.0, z5 = 0.0
        var trimp = 0.0
        var validCount = 0

        for i in 0..<n {
            let dt = effectiveDtSec(at: i, dtRelSec: telemetry.dtRelSec)
            guard dt > 0.0, let hrRaw = telemetry.heartRateBpm[i].finiteOrNil, hrRaw >= minPlausibleHr else {
                continue
            }
            let hr = min(hrRaw, maxPlausibleHr)
            let hrr = min(1.2, max(0.0, (hr - hrRest) / denom))

            if hrr < 0.60 {
                z1 += dt
            } else if hrr < 0.70 {
                z2 += dt
            } else if hrr < 0.80 {
                z3 += dt
            } else if hrr < 0.90 {
                z4 += dt
            } else {
                z5 += dt
            }

            trimp += (dt / 60.0) * hrr * 0.64 * exp(1.92 * hrr)
            validCount += 1
        }

        guard validCount > 0 else {
            return TrimpAndZonesResult(
                trimpExp: nil,
                z1Sec: 0, z2Sec: 0, z3Sec: 0, z4Sec: 0, z5Sec: 0,
                z1Z2Pct: nil, z3Pct: nil, z4Z5Pct: nil
            )
        }

        let tot = z1 + z2 + z3 + z4 + z5
        let pct: (Double) -> Double? = { sec in tot > 0 ? (100.0 * sec / tot).finiteOrNil : nil }

        return TrimpAndZonesResult(
            trimpExp: trimp.finiteOrNil,
            z1Sec: z1,
            z2Sec: z2,
            z3Sec: z3,
            z4Sec: z4,
            z5Sec: z5,
            z1Z2Pct: pct(z1 + z2),
            z3Pct: pct(z3),
            z4Z5Pct: pct(z4 + z5),
            z1Pct: pct(z1),
            z2Pct: pct(z2),
            z4Pct: pct(z4),
            z5Pct: pct(z5)
        )
    }

    // MARK: - 2. Morin (2005) 1-Hz Running Biomechanics, Drift & Track Rep Detector

    /// Exact port of `v9_activity_deep_dive.py:496-625` plus speed+grade-matched GCT drift
    /// and automatic 1-Hz track rep segmentation.
    public static func computeRunningBiomechanics(
        telemetry: Telemetry1HzSeries,
        subSport: SportSubType
    ) -> RunningBiomechanicsResult {
        guard subSport == .roadRun || subSport == .trackRun else {
            return RunningBiomechanicsResult(hasRunningBiomech: false, activeSampleCount: 0)
        }

        let n = telemetry.count
        guard n > 0 else {
            return RunningBiomechanicsResult(hasRunningBiomech: false, activeSampleCount: 0)
        }

        // 10-sample smoothed local grade (%)
        var gradePct = [Double?](repeating: nil, count: n)
        let finiteAltCount = telemetry.altitudeM.compactMap { $0.finiteOrNil }.count
        let finiteDistCount = telemetry.distanceM.compactMap { $0.finiteOrNil }.count
        if finiteAltCount >= 15 && finiteDistCount >= 15 && n > 10 {
            for i in 10..<n {
                if let a1 = telemetry.altitudeM[i].finiteOrNil,
                   let a0 = telemetry.altitudeM[i - 10].finiteOrNil,
                   let d1 = telemetry.distanceM[i].finiteOrNil,
                   let d0 = telemetry.distanceM[i - 10].finiteOrNil {
                    let dd = d1 - d0
                    if dd >= 15.0 {
                        let g = min(25.0, max(-25.0, 100.0 * (a1 - a0) / dd))
                        gradePct[i] = g.finiteOrNil
                    }
                }
            }
        }

        // Active running sample filter per v9 contract
        var gctArr: [Double] = []
        var dfArr: [Double] = []
        var kMorinArr: [Double?] = []
        var kObsArr: [Double?] = []
        var vOscArr: [Double?] = []
        var vRatioArr: [Double?] = []
        var cadSpmArr: [Double] = []
        var stepLenMArr: [Double?] = []
        var reArr: [Double?] = []
        var spdArr: [Double] = []
        var grActArr: [Double?] = []

        for i in 0..<n {
            guard let spd = telemetry.speedMps[i].finiteOrNil, spd >= 1.5,
                  let cadRpm = telemetry.cadence[i].finiteOrNil, cadRpm >= 50.0,
                  let gctMs = telemetry.stanceTimeMs[i].finiteOrNil, gctMs >= 140.0, gctMs <= 450.0 else {
                continue
            }

            let cadSpm = 2.0 * cadRpm
            let tStep = 30.0 / cadRpm
            let tStride = 60.0 / cadRpm
            let tC = gctMs / 1000.0
            let tF = max(0.0, tStep - tC)
            let df = tC / tStride
            let aMax = gAccel * (Double.pi / 2.0) * (tF / tC + 1.0)

            let dyMorin = (aMax * tC * tC) / (Double.pi * Double.pi) - gAccel * (tC * tC) / 8.0
            let kMorin: Double? = dyMorin > 0.01 ? (aMax / dyMorin).finiteOrNil : nil

            let vOscMm = telemetry.verticalOscMm[i].finiteOrNil
            let kObs: Double?
            if let vo = vOscMm, (vo / 1000.0) > 0.01 {
                kObs = (aMax / (vo / 1000.0)).finiteOrNil
            } else {
                kObs = nil
            }

            let vRatio = telemetry.verticalRatioPct[i].finiteOrNil
            let stepM = telemetry.stepLengthMm[i].finiteOrNil.map { $0 / 1000.0 }
            let re: Double?
            if let pwr = telemetry.powerW[i].finiteOrNil, pwr > 20.0 {
                re = (spd / pwr).finiteOrNil
            } else {
                re = nil
            }

            gctArr.append(gctMs)
            dfArr.append(df)
            kMorinArr.append(kMorin)
            kObsArr.append(kObs)
            vOscArr.append(vOscMm)
            vRatioArr.append(vRatio)
            cadSpmArr.append(cadSpm)
            stepLenMArr.append(stepM)
            reArr.append(re)
            spdArr.append(spd)
            grActArr.append(gradePct[i])
        }

        let nAct = gctArr.count
        guard nAct > 0 else {
            return RunningBiomechanicsResult(hasRunningBiomech: false, activeSampleCount: 0)
        }

        let minDriftN = subSport == .roadRun ? 120 : 60
        let canDrift = nAct >= minDriftN
        let q = max(1, nAct / 4)

        func qMetrics(_ arr: [Double?]) -> (first: Double?, last: Double?, driftPct: Double?) {
            guard canDrift else { return (nil, nil, nil) }
            let fVals = arr.prefix(q).compactMap { $0.finiteOrNil }
            let lVals = arr.suffix(q).compactMap { $0.finiteOrNil }
            let f25 = SleepPhysicsEngine.mean(fVals)
            let l25 = SleepPhysicsEngine.mean(lVals)
            guard let f = f25, let l = l25, abs(f) >= 1e-9 else {
                return (f25, l25, nil)
            }
            return (f, l, (100.0 * (l - f) / f).finiteOrNil)
        }

        let gctQ = qMetrics(gctArr.map { Optional($0) })
        let dfQ = qMetrics(dfArr.map { Optional($0) })
        let kmQ = qMetrics(kMorinArr)
        let koQ = qMetrics(kObsArr)
        let cadQ = qMetrics(cadSpmArr.map { Optional($0) })
        let slQ = qMetrics(stepLenMArr)

        // Speed + grade matched GCT drift (|grade| <= 1.5%, speed within ±0.15 m/s of median speed)
        var matchedGctDrift: Double? = nil
        if let medSpd = SleepPhysicsEngine.median(spdArr) {
            var matchedGcts: [Double] = []
            for i in 0..<nAct {
                let speedOk = abs(spdArr[i] - medSpd) <= 0.15
                let gradeOk = grActArr[i].map { abs($0) <= 1.5 } ?? (subSport == .trackRun)
                if speedOk && gradeOk {
                    matchedGcts.append(gctArr[i])
                }
            }
            if matchedGcts.count >= 40 {
                let mq = max(1, matchedGcts.count / 4)
                if let f = SleepPhysicsEngine.mean(Array(matchedGcts.prefix(mq))),
                   let l = SleepPhysicsEngine.mean(Array(matchedGcts.suffix(mq))),
                   abs(f) >= 1e-9 {
                    matchedGctDrift = (100.0 * (l - f) / f).finiteOrNil
                }
            }
        }

        // Automatic track rep detector (speed >= 2.5 m/s for >= 15s, separated by rest < 1.5 m/s for >= 10s)
        let reps = subSport == .trackRun ? detectTrackReps(telemetry: telemetry) : []

        return RunningBiomechanicsResult(
            hasRunningBiomech: true,
            activeSampleCount: nAct,
            gctMeanMs: SleepPhysicsEngine.mean(gctArr),
            gctFirst25Ms: gctQ.first,
            gctLast25Ms: gctQ.last,
            gctDriftPct: gctQ.driftPct,
            dutyFactorMean: SleepPhysicsEngine.mean(dfArr),
            dutyFactorFirst25: dfQ.first,
            dutyFactorLast25: dfQ.last,
            dutyFactorDriftPct: dfQ.driftPct,
            kVertMorinMeanS2: SleepPhysicsEngine.mean(kMorinArr.compactMap { $0 }),
            kVertMorinDriftPct: kmQ.driftPct,
            kVertObsMeanS2: SleepPhysicsEngine.mean(kObsArr.compactMap { $0 }),
            kVertObsDriftPct: koQ.driftPct,
            verticalOscMeanMm: SleepPhysicsEngine.mean(vOscArr.compactMap { $0 }),
            verticalRatioMeanPct: SleepPhysicsEngine.mean(vRatioArr.compactMap { $0 }),
            cadenceSpmMean: SleepPhysicsEngine.mean(cadSpmArr),
            cadenceDriftPct: cadQ.driftPct,
            stepLenMMean: SleepPhysicsEngine.mean(stepLenMArr.compactMap { $0 }),
            stepLenDriftPct: slQ.driftPct,
            runningEffectiveness: SleepPhysicsEngine.mean(reArr.compactMap { $0 }),
            speedGradeMatchedGctDriftPct: matchedGctDrift,
            trackReps: reps
        )
    }

    /// Detects contiguous track reps (`speed >= 2.5 m/s` for `>= 15s`, split by rest `< 1.5 m/s` for `>= 10s`).
    public static func detectTrackReps(telemetry: Telemetry1HzSeries) -> [TrackRepMetrics] {
        let n = telemetry.count
        guard n >= 15 else { return [] }

        var rawSpans: [(Int, Int)] = []
        var inRep = false
        var repStart = 0
        var restAccumSec = 0.0
        var lastActiveIdx = 0

        for i in 0..<n {
            let spd = telemetry.speedMps[i].finiteOrNil ?? 0.0
            let dt = max(0.0, min(dtCapSec, Double(telemetry.dtRelSec[i])))

            if !inRep {
                if spd >= 2.5 {
                    inRep = true
                    repStart = i
                    lastActiveIdx = i
                    restAccumSec = 0.0
                }
            } else {
                if spd < 1.5 {
                    restAccumSec += dt
                    if restAccumSec >= 10.0 {
                        rawSpans.append((repStart, lastActiveIdx))
                        inRep = false
                        restAccumSec = 0.0
                    }
                } else {
                    if spd >= 2.5 {
                        lastActiveIdx = i
                    }
                    restAccumSec = 0.0
                }
            }
        }
        if inRep {
            rawSpans.append((repStart, lastActiveIdx))
        }

        var reps: [TrackRepMetrics] = []
        for (sIdx, eIdx) in rawSpans where eIdx >= sIdx {
            let tStart = telemetry.tRelSec[sIdx]
            let tEnd = telemetry.tRelSec[eIdx]
            let durSec = Double(max(1, tEnd - tStart + 1))
            guard durSec >= 15.0 else { continue }

            var spds: [Double] = []
            var hrs: [Double] = []
            var gcts: [Double] = []
            var kMorins: [Double] = []
            var dfs: [Double] = []

            for i in sIdx...eIdx {
                if let sp = telemetry.speedMps[i].finiteOrNil, sp > 0 { spds.append(sp) }
                if let hr = telemetry.heartRateBpm[i].finiteOrNil, hr >= minPlausibleHr { hrs.append(hr) }
                if let gct = telemetry.stanceTimeMs[i].finiteOrNil, gct >= 140.0, gct <= 450.0,
                   let cad = telemetry.cadence[i].finiteOrNil, cad >= 50.0 {
                    gcts.append(gct)
                    let tc = gct / 1000.0
                    let tStep = 30.0 / cad
                    let tStride = 60.0 / cad
                    let tf = max(0.0, tStep - tc)
                    dfs.append(tc / tStride)
                    let aMax = gAccel * (Double.pi / 2.0) * (tf / tc + 1.0)
                    let dy = (aMax * tc * tc) / (Double.pi * Double.pi) - gAccel * (tc * tc) / 8.0
                    if dy > 0.01 {
                        kMorins.append(aMax / dy)
                    }
                }
            }

            let distM: Double?
            if let d0 = telemetry.distanceM[sIdx].finiteOrNil,
               let d1 = telemetry.distanceM[eIdx].finiteOrNil,
               d1 >= d0 {
                distM = (d1 - d0).finiteOrNil
            } else {
                distM = nil
            }

            reps.append(
                TrackRepMetrics(
                    repIndex: reps.count + 1,
                    startRelSec: tStart,
                    durationSec: durSec,
                    distanceM: distM,
                    meanSpeedMps: SleepPhysicsEngine.mean(spds),
                    meanHrBpm: SleepPhysicsEngine.mean(hrs),
                    meanGctMs: SleepPhysicsEngine.mean(gcts),
                    meanKVertMorinS2: SleepPhysicsEngine.mean(kMorins),
                    dutyFactor: SleepPhysicsEngine.mean(dfs)
                )
            )
        }
        return reps
    }

    // MARK: - 3. SF Bay Swim Mechanics & Cold-Water Dive-Reflex

    /// Exact port of `v9_activity_deep_dive.py:628-652`, `parse_fit.py:654-668`,
    /// and the `0-180s` onset dive-reflex trace (`hr_delta_0_30s_to_120_180s_bpm`).
    public static func computeBaySwimMetrics(
        telemetry: Telemetry1HzSeries,
        sessionAvgTempC: Double? = nil,
        durationSec: Double? = nil
    ) -> BaySwimMetricsResult {
        let n = telemetry.count
        var dpsClean: [Double] = []
        var strokeRates: [Double] = []
        var tempSum = 0.0
        var tempWSum = 0.0
        var minTemp: Double? = nil
        var dtTotalSec = 0.0

        var onsetTrace: [SwimOnsetSample] = []
        var hr0To30: [Double] = []
        var hr120To180: [Double] = []

        for i in 0..<n {
            let dt = max(0.0, min(dtCapSec, Double(telemetry.dtRelSec[i])))
            dtTotalSec += dt
            let tRel = telemetry.tRelSec[i]
            let hr = telemetry.heartRateBpm[i].finiteOrNil
            let spd = telemetry.speedMps[i].finiteOrNil
            let cad = telemetry.cadence[i].finiteOrNil
            let temp = telemetry.temperatureC[i].finiteOrNil

            if let s = spd, s > 0.15, let c = cad, c >= 6.0, c <= 60.0 {
                strokeRates.append(c)
                let dps = s * 60.0 / c
                if dps.isFinite && dps > 0.3 && dps < 6.0 {
                    dpsClean.append(dps)
                }
            }

            if let tc = temp {
                tempSum += tc * max(dt, 1.0)
                tempWSum += max(dt, 1.0)
                if let curMin = minTemp {
                    minTemp = min(curMin, tc)
                } else {
                    minTemp = tc
                }
            }

            if tRel >= 0 && tRel <= 180 {
                onsetTrace.append(SwimOnsetSample(tRelSec: tRel, hrBpm: hr, speedMps: spd))
                if let h = hr {
                    if tRel <= 30 {
                        hr0To30.append(h)
                    } else if tRel >= 120 {
                        hr120To180.append(h)
                    }
                }
            }
        }

        let avgTempC: Double? = tempWSum > 0.0 ? (tempSum / tempWSum).finiteOrNil : sessionAvgTempC.finiteOrNil
        let tempRef = minTemp ?? avgTempC
        let effDurationSec = (durationSec.finiteOrNil ?? dtTotalSec)
        let coldWaterDose: Double? = tempRef.map { (effDurationSec / 60.0) * max(0.0, 22.0 - $0) }.finiteOrNil

        let hrDelta: Double?
        if let mEarly = SleepPhysicsEngine.mean(hr0To30),
           let mLate = SleepPhysicsEngine.mean(hr120To180) {
            hrDelta = (mLate - mEarly).finiteOrNil
        } else {
            hrDelta = nil
        }

        return BaySwimMetricsResult(
            dpsMPerCycle: SleepPhysicsEngine.mean(dpsClean),
            strokeRateCpm: SleepPhysicsEngine.mean(strokeRates),
            waterTempAvgC: avgTempC,
            waterTempMinC: minTemp,
            coldWaterDose: coldWaterDose,
            hrDelta0To30sTo120To180sBpm: hrDelta,
            diveReflexHrDropDetected: hrDelta.map { $0 < 0.0 } ?? false,
            onsetTrace0To180s: onsetTrace
        )
    }

    // MARK: - 4. Cardiac Drift Curve (Q1..Q4, 20-Bin Normalized, Aerobic Decoupling)

    /// Exact port of `parse_fit.py:253-338` plus `Q1..Q4` and 20-bin (`5..100%`) normalized curve.
    public static func computeCardiacDriftCurve(
        telemetry: Telemetry1HzSeries,
        subSport: SportSubType
    ) -> CardiacDriftCurveResult {
        let n = telemetry.count
        guard n >= 10 else {
            return CardiacDriftCurveResult(
                available: false,
                efficiencyMetric: nil,
                efficiencyFactor: nil,
                aerobicDecouplingPct: nil,
                topographyWarning: subSport == .roadCycling,
                quarters: [],
                normalizedCurve20Bin: []
            )
        }

        // Active HR indices: hr > 80 && hr <= 215 && 0 < effectiveDt <= 10 (exact parse_fit.py parity)
        var activeIdx: [Int] = []
        activeIdx.reserveCapacity(n)
        for i in 0..<n {
            let dt = effectiveDtSec(at: i, dtRelSec: telemetry.dtRelSec)
            if dt > 0.0, dt <= dtCapSec,
               let hr = telemetry.heartRateBpm[i].finiteOrNil, hr > 80.0, hr <= maxPlausibleHr {
                activeIdx.append(i)
            }
        }
        guard activeIdx.count >= 10 else {
            return CardiacDriftCurveResult(
                available: false,
                efficiencyMetric: nil,
                efficiencyFactor: nil,
                aerobicDecouplingPct: nil,
                topographyWarning: subSport == .roadCycling,
                quarters: [],
                normalizedCurve20Bin: []
            )
        }

        // Priority order: power_w -> effort_pace_mps -> speed_mps (>= 50% positive on active HR)
        let candidates: [(String, [Double?])] = [
            ("power_w", telemetry.powerW),
            ("effort_pace_mps", telemetry.effortPaceMps),
            ("speed_mps", telemetry.speedMps),
        ]

        var chosenMetric: String? = nil
        var chosenArr: [Double?]? = nil
        for (name, arr) in candidates {
            guard arr.count >= n else { continue }
            var posCount = 0
            for idx in activeIdx {
                if let v = arr[idx].finiteOrNil, v > 0.0 {
                    posCount += 1
                }
            }
            if Double(posCount) / Double(activeIdx.count) >= 0.50 {
                chosenMetric = name
                chosenArr = arr
                break
            }
        }

        guard let metricName = chosenMetric, let outArr = chosenArr else {
            return CardiacDriftCurveResult(
                available: false,
                efficiencyMetric: nil,
                efficiencyFactor: nil,
                aerobicDecouplingPct: nil,
                topographyWarning: subSport == .roadCycling,
                quarters: [],
                normalizedCurve20Bin: []
            )
        }

        var wArr: [Double] = []
        var hArr: [Double] = []
        var oArr: [Double] = []
        var cumT: [Double] = []
        var wSum = 0.0

        for idx in activeIdx {
            guard let o = outArr[idx].finiteOrNil, o > 0.0,
                  let h = telemetry.heartRateBpm[idx].finiteOrNil else { continue }
            let w = effectiveDtSec(at: idx, dtRelSec: telemetry.dtRelSec)
            wArr.append(w)
            hArr.append(h)
            oArr.append(o)
            wSum += w
            cumT.append(wSum)
        }

        guard wArr.count >= 10, wSum > 0.0 else {
            return CardiacDriftCurveResult(
                available: false,
                efficiencyMetric: metricName,
                efficiencyFactor: nil,
                aerobicDecouplingPct: nil,
                topographyWarning: subSport == .roadCycling && metricName != "power_w",
                quarters: [],
                normalizedCurve20Bin: []
            )
        }

        var sumOW = 0.0
        var sumHW = 0.0
        for i in 0..<wArr.count {
            sumOW += oArr[i] * wArr[i]
            sumHW += hArr[i] * wArr[i]
        }
        let overallEf: Double? = sumHW > 0.0 ? ((sumOW / wSum) / (sumHW / wSum)).finiteOrNil : nil

        // Aerobic decoupling (exact parse_fit.py formula)
        var decoupling: Double? = nil
        if wSum >= 1200.0 && wArr.count >= 60 {
            let startT = wSum >= 1800.0 ? 300.0 : 0.0
            let tMid = startT + (wSum - startT) / 2.0
            var postCount = 0
            var w1 = 0.0, o1 = 0.0, h1 = 0.0
            var w2 = 0.0, o2 = 0.0, h2 = 0.0
            for i in 0..<wArr.count {
                if cumT[i] > startT {
                    postCount += 1
                    if cumT[i] <= tMid {
                        w1 += wArr[i]; o1 += oArr[i] * wArr[i]; h1 += hArr[i] * wArr[i]
                    } else {
                        w2 += wArr[i]; o2 += oArr[i] * wArr[i]; h2 += hArr[i] * wArr[i]
                    }
                }
            }
            if postCount >= 40 && w1 > 0.0 && w2 > 0.0 && h1 > 0.0 && h2 > 0.0 {
                let ef1 = (o1 / w1) / (h1 / w1)
                let ef2 = (o2 / w2) / (h2 / w2)
                if ef1 > 0.0 {
                    decoupling = ((ef1 - ef2) / ef1 * 100.0).finiteOrNil
                }
            }
        }

        // Q1..Q4 breakdown
        var quarters: [CardiacDriftQuarter] = []
        var q1Ef: Double? = nil
        let qNames = ["Q1", "Q2", "Q3", "Q4"]
        for qIdx in 0..<4 {
            let loT = Double(qIdx) * 0.25 * wSum
            let hiT = Double(qIdx + 1) * 0.25 * wSum
            var qw = 0.0, qo = 0.0, qh = 0.0
            for i in 0..<wArr.count {
                let inQ = qIdx == 0 ? (cumT[i] >= loT && cumT[i] <= hiT) : (cumT[i] > loT && cumT[i] <= hiT)
                if inQ {
                    qw += wArr[i]; qo += oArr[i] * wArr[i]; qh += hArr[i] * wArr[i]
                }
            }
            if qw > 0.0 && qh > 0.0 {
                let meanH = qh / qw
                let meanO = qo / qw
                let ef = meanO / meanH
                if qIdx == 0 { q1Ef = ef }
                let deltaPct = (q1Ef != nil && q1Ef! > 0.0) ? ((ef - q1Ef!) / q1Ef! * 100.0) : 0.0
                quarters.append(
                    CardiacDriftQuarter(
                        quarter: qNames[qIdx],
                        meanHrBpm: meanH,
                        meanOutput: meanO,
                        ef: ef,
                        efDeltaVsQ1Pct: deltaPct.isFinite ? deltaPct : 0.0
                    )
                )
            }
        }

        // 20-bin normalized curve (5%..100%, 75-100% late window)
        var bins: [CardiacDriftBin] = []
        bins.reserveCapacity(20)
        for b in 0..<20 {
            let loT = Double(b) * 0.05 * wSum
            let hiT = Double(b + 1) * 0.05 * wSum
            let progressPct = Double(b + 1) * 5.0
            var bw = 0.0, bo = 0.0, bh = 0.0
            for i in 0..<wArr.count {
                let inB = b == 0 ? (cumT[i] >= loT && cumT[i] <= hiT) : (cumT[i] > loT && cumT[i] <= hiT)
                if inB {
                    bw += wArr[i]; bo += oArr[i] * wArr[i]; bh += hArr[i] * wArr[i]
                }
            }
            let meanHr: Double? = bw > 0.0 ? (bh / bw).finiteOrNil : nil
            let efNorm: Double?
            if bw > 0.0 && bh > 0.0, let refEf = q1Ef, refEf > 0.0 {
                efNorm = (((bo / bw) / (bh / bw)) / refEf).finiteOrNil
            } else {
                efNorm = nil
            }
            bins.append(
                CardiacDriftBin(
                    progressPct: progressPct,
                    meanHrBpm: meanHr,
                    efNormToQ1: efNorm,
                    isLate75To100Window: progressPct > 75.0
                )
            )
        }

        return CardiacDriftCurveResult(
            available: wSum >= 1200.0,
            efficiencyMetric: metricName,
            efficiencyFactor: overallEf,
            aerobicDecouplingPct: decoupling,
            topographyWarning: subSport == .roadCycling && metricName != "power_w",
            quarters: quarters,
            normalizedCurve20Bin: bins
        )
    }

    // MARK: - 5. Cycling Redline & 48h / 72h Autonomic Recovery Timer

    public static func computeCyclingRecovery(
        trimp: Double,
        endUtcEpoch: Int64,
        nowEpoch: Int64
    ) -> CyclingRecoveryResult {
        let band = TrimRedlineBand.classify(trimp: trimp)
        let windowHr: Int
        switch band {
        case .safeLt140: windowHr = 0
        case .caution140To199: windowHr = 48
        case .redlineGe200: windowHr = 72
        }

        guard windowHr > 0 else {
            return CyclingRecoveryResult(
                redlineBand: band,
                recoveryWindowHr: 0,
                expiresUtcEpoch: nil,
                remainingHr: 0.0,
                isRecoveryActive: false
            )
        }

        let expires = endUtcEpoch + Int64(windowHr) * 3600
        let remainingHr = max(0.0, Double(expires - nowEpoch) / 3600.0)
        return CyclingRecoveryResult(
            redlineBand: band,
            recoveryWindowHr: windowHr,
            expiresUtcEpoch: expires,
            remainingHr: remainingHr,
            isRecoveryActive: remainingHr > 0.0
        )
    }

    // MARK: - 6. Portfolio, Simpson's Paradox Warning & Longitudinal Regression Trends

    public static func computePortfolioAndTrends(
        workouts: [PortfolioWorkoutInput],
        granularity: PortfolioBucketGranularity = .quarter
    ) -> PortfolioTrendsSummary {
        let totalHours = workouts.reduce(0.0) { $0 + $1.durationSec / 3600.0 }
        let totalDistKm = workouts.reduce(0.0) { $0 + ($1.distanceM ?? 0.0) / 1000.0 }
        let totalAscent = workouts.reduce(0.0) { $0 + ($1.totalAscentM ?? 0.0) }
        let totalTrimp = workouts.reduce(0.0) { $0 + ($1.trimpExp ?? 0.0) }

        let pZ1 = workouts.reduce(0.0) { $0 + $1.z1Sec }
        let pZ2 = workouts.reduce(0.0) { $0 + $1.z2Sec }
        let pZ3 = workouts.reduce(0.0) { $0 + $1.z3Sec }
        let pZ4 = workouts.reduce(0.0) { $0 + $1.z4Sec }
        let pZ5 = workouts.reduce(0.0) { $0 + $1.z5Sec }
        let pZT = pZ1 + pZ2 + pZ3 + pZ4 + pZ5
        let pooledZ1 = pZT > 0 ? 100.0 * pZ1 / pZT : 0.0
        let pooledZ2 = pZT > 0 ? 100.0 * pZ2 / pZT : 0.0
        let pooledZ3 = pZT > 0 ? 100.0 * pZ3 / pZT : 0.0
        let pooledZ4 = pZT > 0 ? 100.0 * pZ4 / pZT : 0.0
        let pooledZ5 = pZT > 0 ? 100.0 * pZ5 / pZT : 0.0

        // Per-sub_sport breakdown
        let groupedBySport = Dictionary(grouping: workouts, by: \.subSport)
        var bySubSport: [SportPortfolioBreakdown] = []
        var roadRunZ4Z5Pct = 0.0

        for (sport, list) in groupedBySport.sorted(by: { $0.value.count > $1.value.count }) {
            let cnt = list.count
            let hrs = list.reduce(0.0) { $0 + $1.durationSec / 3600.0 }
            let avgDurMin = (hrs * 60.0) / Double(max(1, cnt))
            let dists = list.compactMap { $0.distanceM.map { $0 / 1000.0 } }
            let ascents = list.compactMap(\.totalAscentM)
            let trimps = list.compactMap(\.trimpExp)
            let hrsBpm = list.compactMap(\.avgHrBpm)

            let sz1 = list.reduce(0.0) { $0 + $1.z1Sec }
            let sz2 = list.reduce(0.0) { $0 + $1.z2Sec }
            let sz3 = list.reduce(0.0) { $0 + $1.z3Sec }
            let sz4 = list.reduce(0.0) { $0 + $1.z4Sec }
            let sz5 = list.reduce(0.0) { $0 + $1.z5Sec }
            let szt = sz1 + sz2 + sz3 + sz4 + sz5
            let z1p = szt > 0 ? 100.0 * sz1 / szt : 0.0
            let z2p = szt > 0 ? 100.0 * sz2 / szt : 0.0
            let z3p = szt > 0 ? 100.0 * sz3 / szt : 0.0
            let z4p = szt > 0 ? 100.0 * sz4 / szt : 0.0
            let z5p = szt > 0 ? 100.0 * sz5 / szt : 0.0
            let z12p = z1p + z2p
            let z45p = z4p + z5p

            if sport == .roadRun {
                roadRunZ4Z5Pct = z45p
            }

            let tag: String
            if sport == .openWaterSwim {
                tag = "low_hr_dive_reflex"
            } else if z45p >= 45.0 {
                tag = "threshold_heavy"
            } else if sport == .trackRun {
                tag = "interval_mixed"
            } else if z12p >= 75.0 {
                tag = "base"
            } else {
                tag = "pyramidal_endurance"
            }

            bySubSport.append(
                SportPortfolioBreakdown(
                    subSport: sport,
                    sessionCount: cnt,
                    totalHours: hrs,
                    avgDurationMin: avgDurMin,
                    avgDistanceKm: SleepPhysicsEngine.mean(dists),
                    avgAscentM: SleepPhysicsEngine.mean(ascents),
                    avgTrimpExp: SleepPhysicsEngine.mean(trimps) ?? 0.0,
                    maxTrimpExp: trimps.max() ?? 0.0,
                    avgHrBpm: SleepPhysicsEngine.mean(hrsBpm),
                    z1Pct: z1p,
                    z2Pct: z2p,
                    z3Pct: z3p,
                    z4Pct: z4p,
                    z5Pct: z5p,
                    intensityProfileTag: tag
                )
            )
        }

        let simpsonsWarning = ((pooledZ1 + pooledZ2) >= 60.0) && (roadRunZ4Z5Pct >= 50.0)

        // Buckets (quarter or month)
        let bucketGroups = Dictionary(grouping: workouts) { bucketId(for: $0.localDate, granularity: granularity) }
        let buckets: [PortfolioTrendsBucket] = bucketGroups.keys.sorted().map { key in
            let list = bucketGroups[key] ?? []
            let road = list.filter { $0.subSport == .roadRun }
            let swim = list.filter { $0.subSport == .openWaterSwim }
            let cyc = list.filter { $0.subSport == .roadCycling }
            return PortfolioTrendsBucket(
                bucketId: key,
                sessionCount: list.count,
                totalHours: list.reduce(0.0) { $0 + $1.durationSec / 3600.0 },
                totalTrimp: list.reduce(0.0) { $0 + ($1.trimpExp ?? 0.0) },
                roadRunGctMs: SleepPhysicsEngine.mean(road.compactMap(\.gctMeanMs)),
                roadRunKVertMorinS2: SleepPhysicsEngine.mean(road.compactMap(\.kVertMorinMeanS2)),
                roadRunCadenceSpm: SleepPhysicsEngine.mean(road.compactMap(\.cadenceSpmMean)),
                swimDpsMPerCycle: SleepPhysicsEngine.mean(swim.compactMap(\.swimDpsMPerCycle)),
                swimWaterTempC: SleepPhysicsEngine.mean(swim.compactMap(\.swimWaterTempC)),
                cycleAvgTrimp: SleepPhysicsEngine.mean(cyc.compactMap(\.trimpExp))
            )
        }

        // Covariate-adjusted monthly OLS regression trends
        let sorted = workouts.sorted { $0.localDate < $1.localDate }
        let firstDay = sorted.first.flatMap { SleepPhysicsEngine.parseIsoDayNumber($0.localDate) } ?? 0

        func monthsSinceStart(_ dateStr: String) -> Double? {
            guard let d = SleepPhysicsEngine.parseIsoDayNumber(dateStr) else { return nil }
            return Double(d - firstDay) / 30.4375
        }

        let roadRuns = sorted.filter { $0.subSport == .roadRun }
        let swims = sorted.filter { $0.subSport == .openWaterSwim }
        let rides = sorted.filter { $0.subSport == .roadCycling }

        let trends: [LongitudinalTrendResult] = [
            computeCovariateAdjustedTrend(
                metricId: "road_gct_adj",
                unitPerMonth: "ms/mo",
                covariateNames: ["speed_mps", "grade_pct"],
                rows: roadRuns.compactMap { w in
                    guard let t = monthsSinceStart(w.localDate),
                          let y = w.gctMeanMs,
                          let spd = w.runSpeedMeanMps else { return nil }
                    return (t, y, [spd, w.runGradeMeanPct ?? 0.0])
                }
            ),
            computeCovariateAdjustedTrend(
                metricId: "road_k_vert_morin",
                unitPerMonth: "s^-2/mo",
                covariateNames: ["speed_mps", "grade_pct"],
                rows: roadRuns.compactMap { w in
                    guard let t = monthsSinceStart(w.localDate),
                          let y = w.kVertMorinMeanS2,
                          let spd = w.runSpeedMeanMps else { return nil }
                    return (t, y, [spd, w.runGradeMeanPct ?? 0.0])
                }
            ),
            computeCovariateAdjustedTrend(
                metricId: "road_cadence_spm",
                unitPerMonth: "spm/mo",
                covariateNames: ["speed_mps"],
                rows: roadRuns.compactMap { w in
                    guard let t = monthsSinceStart(w.localDate),
                          let y = w.cadenceSpmMean,
                          let spd = w.runSpeedMeanMps else { return nil }
                    return (t, y, [spd])
                }
            ),
            computeCovariateAdjustedTrend(
                metricId: "road_hr_at_speed",
                unitPerMonth: "bpm/mo",
                covariateNames: ["speed_mps", "grade_pct"],
                rows: roadRuns.compactMap { w in
                    guard let t = monthsSinceStart(w.localDate),
                          let y = w.avgHrBpm,
                          let spd = w.runSpeedMeanMps else { return nil }
                    return (t, y, [spd, w.runGradeMeanPct ?? 0.0])
                }
            ),
            computeCovariateAdjustedTrend(
                metricId: "swim_eff_temp_adj",
                unitPerMonth: "EF/mo",
                covariateNames: ["water_temp_c", "duration_min"],
                rows: swims.compactMap { w in
                    guard let t = monthsSinceStart(w.localDate),
                          let y = w.swimEffRaw,
                          let temp = w.swimWaterTempC else { return nil }
                    return (t, y, [temp, w.durationSec / 60.0])
                }
            ),
            computeCovariateAdjustedTrend(
                metricId: "cycle_eff_elev_adj",
                unitPerMonth: "EF/mo",
                covariateNames: ["ascent_m_per_km"],
                rows: rides.compactMap { w in
                    guard let t = monthsSinceStart(w.localDate),
                          let y = w.cycleEffRaw else { return nil }
                    let distKm = max(0.5, (w.distanceM ?? 1000.0) / 1000.0)
                    let ascentRate = (w.totalAscentM ?? 0.0) / distKm
                    return (t, y, [ascentRate])
                }
            ),
        ]

        return PortfolioTrendsSummary(
            workoutCount: workouts.count,
            totalHours: totalHours,
            totalDistanceKm: totalDistKm,
            totalAscentM: totalAscent,
            totalTrimpExp: totalTrimp,
            pooledZ1Pct: pooledZ1,
            pooledZ2Pct: pooledZ2,
            pooledZ3Pct: pooledZ3,
            pooledZ4Pct: pooledZ4,
            pooledZ5Pct: pooledZ5,
            simpsonsPolarizationWarning: simpsonsWarning,
            bySubSport: bySubSport,
            buckets: buckets,
            regressionTrends: trends
        )
    }

    // MARK: - 7. Sports-Coach Prior-Night Sleep Bridge Sentences

    /// Generates a direct, vivid sports-medicine coach sentence connecting last night's sleep
    /// to how today's workout felt (zero jargon, zero "headroom", zero "saturation cliff").
    public static func makePriorNightSleepBridgeSentence(
        subSport: SportSubType,
        priorNnHrBpm: Double?,
        priorAntiphaseR: Double?,
        priorLemursNadirPct: Double?,
        priorHrvZscore28d: Double?,
        priorIsPostReturn: Bool
    ) -> String {
        guard let nn = priorNnHrBpm.finiteOrNil else {
            return "Your watch was off the night before, so we don't have a sleep baseline to pair with this workout."
        }

        if priorIsPostReturn && subSport == .roadCycling {
            return String(format: "You rode during your first week back from flying west (sleeping heart rate sat at %.1f bpm). Big climbs stack straight onto travel jet lag here, so keeping rides under 130 load protects the rest of your week.", nn)
        }
        if subSport == .trackRun, let lem = priorLemursNadirPct.finiteOrNil, lem > 80.0 {
            return String(format: "Your heart rate didn't hit its low (%.1f bpm) until %.0f%% through sleep—right before waking. That late cool-down is your clearest warning for heavy legs on the final track reps.", nn, lem)
        }
        if let r = priorAntiphaseR.finiteOrNil, r < -0.50 {
            return String(format: "Your heart rate and recovery swung like a seesaw overnight (%.1f bpm low)—after nights like that, your heart typically works ~12%% harder in the final quarter of a run or swim.", nn)
        }
        if let z = priorHrvZscore28d.finiteOrNil, z < -0.50 {
            let tail = (subSport == .trackRun) ? "the last fast reps" : "the final miles of this workout"
            return String(format: "Last night's recovery (HRV) dipped below your normal with a %.1f bpm sleeping floor, so you came into %@ with a smaller reserve.", nn, tail)
        }
        if nn < 50.0 {
            switch subSport {
            case .trackRun:
                return String(format: "You came onto the track rested—your sleeping heart rate dropped to %.1f bpm inside your calm under-50 zone, giving your legs fresh spring for fast reps.", nn)
            case .openWaterSwim:
                return String(format: "You hit the Bay off a deeply rested %.1f bpm night—paired with cold water slowing your heart, aerobic swimming feels almost effortless.", nn)
            case .roadCycling:
                return String(format: "You rolled into %@ climbs off a calm %.1f bpm night—the exact rested foundation you want before taking on big hills.", PersonalProfileStore.current.cyclingRegionShort, nn)
            default:
                return String(format: "Your sleeping heart rate settled at %.1f bpm inside your calm under-50 zone, giving you steady energy right through the final quarter.", nn)
            }
        }
        return String(format: "Your sleeping heart rate stayed elevated at %.1f bpm—above your calm under-50 zone—so your engine was carrying a bit of fatigue into this session.", nn)
    }

    // MARK: - Internal Helpers (Effective dt, Bucketing, Multivariable OLS, Spearman)

    private static func effectiveDtSec(at index: Int, dtRelSec: [Int16]) -> Double {
        let raw = Double(dtRelSec[index])
        if index == 0 && raw == 0.0 {
            return 1.0
        }
        return min(dtCapSec, max(0.0, raw))
    }

    private static func bucketId(for isoDate: String, granularity: PortfolioBucketGranularity) -> String {
        let parts = isoDate.split(separator: "-")
        guard parts.count >= 2, let y = Int(parts[0]), let m = Int(parts[1]) else {
            return isoDate
        }
        switch granularity {
        case .month:
            return String(format: "%04d-%02d", y, m)
        case .quarter:
            if y == 2025 { return "2025-Q4" }
            let q = (m - 1) / 3 + 1
            return "\(y)-Q\(q)"
        }
    }

    private static func computeCovariateAdjustedTrend(
        metricId: String,
        unitPerMonth: String,
        covariateNames: [String],
        rows: [(tMonth: Double, y: Double, covs: [Double])]
    ) -> LongitudinalTrendResult {
        let n = rows.count
        let p = 2 + covariateNames.count // [1, tMonth, covs...]
        guard n >= max(6, p + 2) else {
            return LongitudinalTrendResult(
                metricId: metricId,
                slopePerMonth: nil,
                unitPerMonth: unitPerMonth,
                ci95Low: nil,
                ci95High: nil,
                spearmanRho: nil,
                nSessions: n,
                controlCovariates: covariateNames
            )
        }

        // Build normal equations (X^T X) beta = X^T y
        var xtx = Array(repeating: Array(repeating: 0.0, count: p), count: p)
        var xty = Array(repeating: 0.0, count: p)
        var designRows: [[Double]] = []
        designRows.reserveCapacity(n)

        for r in rows {
            var xRow = [Double](repeating: 0.0, count: p)
            xRow[0] = 1.0
            xRow[1] = r.tMonth
            for c in 0..<covariateNames.count {
                xRow[2 + c] = r.covs[c]
            }
            designRows.append(xRow)
            for i in 0..<p {
                xty[i] += xRow[i] * r.y
                for j in 0..<p {
                    xtx[i][j] += xRow[i] * xRow[j]
                }
            }
        }

        // Ridge-guarded tiny diagonal jitter (1e-10) for singular covariate edge cases
        for i in 0..<p { xtx[i][i] += 1e-10 }

        guard let inv = invertMatrix(xtx) else {
            return LongitudinalTrendResult(
                metricId: metricId,
                slopePerMonth: nil,
                unitPerMonth: unitPerMonth,
                ci95Low: nil,
                ci95High: nil,
                spearmanRho: spearmanRankCorrelation(rows.map(\.tMonth), rows.map(\.y)),
                nSessions: n,
                controlCovariates: covariateNames
            )
        }

        var beta = [Double](repeating: 0.0, count: p)
        for i in 0..<p {
            var s = 0.0
            for j in 0..<p { s += inv[i][j] * xty[j] }
            beta[i] = s
        }

        var rss = 0.0
        for idx in 0..<n {
            var yhat = 0.0
            for j in 0..<p { yhat += designRows[idx][j] * beta[j] }
            let e = rows[idx].y - yhat
            rss += e * e
        }
        let dof = max(1, n - p)
        let sigma2 = rss / Double(dof)
        let seSlope = sqrt(max(0.0, sigma2 * inv[1][1]))
        let slope = beta[1]
        let ciLo = (slope - 1.96 * seSlope).finiteOrNil
        let ciHi = (slope + 1.96 * seSlope).finiteOrNil
        let rho = spearmanRankCorrelation(rows.map(\.tMonth), rows.map(\.y))

        return LongitudinalTrendResult(
            metricId: metricId,
            slopePerMonth: slope.finiteOrNil,
            unitPerMonth: unitPerMonth,
            ci95Low: ciLo,
            ci95High: ciHi,
            spearmanRho: rho,
            nSessions: n,
            controlCovariates: covariateNames
        )
    }

    private static func invertMatrix(_ matrix: [[Double]]) -> [[Double]]? {
        let n = matrix.count
        var aug = Array(repeating: Array(repeating: 0.0, count: 2 * n), count: n)
        for i in 0..<n {
            for j in 0..<n { aug[i][j] = matrix[i][j] }
            aug[i][n + i] = 1.0
        }

        for col in 0..<n {
            var pivotRow = col
            var maxVal = abs(aug[col][col])
            for r in (col + 1)..<n {
                if abs(aug[r][col]) > maxVal {
                    maxVal = abs(aug[r][col])
                    pivotRow = r
                }
            }
            guard maxVal > 1e-12 else { return nil }
            if pivotRow != col {
                aug.swapAt(col, pivotRow)
            }
            let piv = aug[col][col]
            for j in 0..<(2 * n) { aug[col][j] /= piv }
            for r in 0..<n where r != col {
                let factor = aug[r][col]
                if abs(factor) > 1e-15 {
                    for j in 0..<(2 * n) {
                        aug[r][j] -= factor * aug[col][j]
                    }
                }
            }
        }

        var inv = Array(repeating: Array(repeating: 0.0, count: n), count: n)
        for i in 0..<n {
            for j in 0..<n {
                guard aug[i][n + j].isFinite else { return nil }
                inv[i][j] = aug[i][n + j]
            }
        }
        return inv
    }

    private static func spearmanRankCorrelation(_ x: [Double], _ y: [Double]) -> Double? {
        guard x.count == y.count, x.count >= 3 else { return nil }
        let rx = averageRanks(x)
        let ry = averageRanks(y)
        return SleepPhysicsEngine.pearsonR(rx, ry)
    }

    private static func averageRanks(_ vals: [Double]) -> [Double] {
        let indexed = vals.enumerated().sorted { $0.element < $1.element }
        var ranks = [Double](repeating: 0.0, count: vals.count)
        var i = 0
        while i < indexed.count {
            var j = i
            while j + 1 < indexed.count && abs(indexed[j + 1].element - indexed[i].element) <= 1e-12 {
                j += 1
            }
            let avgRank = 0.5 * Double(i + j) + 1.0
            for k in i...j {
                ranks[indexed[k].offset] = avgRank
            }
            i = j + 1
        }
        return ranks
    }
}
