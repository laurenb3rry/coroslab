import Foundation
import GRDB

// MARK: - Repository Transfer Models (Sendable)

public struct DailyNightRow: Codable, Sendable, Equatable, Identifiable {
    public var id: String { bioDate }

    public let bioDate: String
    public let hasMainSleep: Bool
    public let isSplitMainSleep: Bool
    public let mainSegmentCount: Int
    public let napSegmentCount: Int
    public let mainStartUtc: Int64?
    public let mainEndUtc: Int64?
    public let tzOffsetMin: Int?
    public let sleepOnsetLocalHr: Double?
    public let sleepOffsetLocalHr: Double?
    public let sleepMidpointLocalHr: Double?
    public let mainSleepAsleepMin: Double?
    public let mainSleepPeriodMin: Double?
    public let napTotalMin: Double?
    public let sleepEfficiencyPct: Double?
    public let sleepDebt1dMin: Double?
    public let sleepDebt3dMin: Double?
    public let sleepScore: Double?
    public let deepPct: Double?
    public let lightPct: Double?
    public let remPct: Double?
    public let awakePct: Double?
    public let awakeMin: Double?
    public let preSleepStress3hMean: Double?
    public let onsetStress60mMean: Double?
    public let inSleepStressMean: Double?
    public let inSleepHrvMean: Double?
    public let hrvZscore28d: Double?
    public let wearCoveragePct: Double?

    // gold_sleep_architecture_ste
    public let deepMin: Double?
    public let lightMin: Double?
    public let remMin: Double?
    public let awakeBlockMin: Double?

    // gold_hr_nadir_kinetics
    public let hasOvernightHr: Bool
    public let hrMeanBpm: Double?
    public let rawMinHrBpm: Double?
    public let nnHrBpm: Double?
    public let nnHrZscore28d: Double?
    public let timeToNadirMin: Double?
    public let timeToNadirPct: Double?
    public let hrDipSlopeFirst3h: Double?
    public let hammockIndex: Double?

    // gold_ultradian_waves
    public let hrHrvAntiphaseR: Double?
    public let ultradianHrvPeriodMin: Double?
    public let ultradianHrvPower: Double?
    public let hrvDeepMeanMs: Double?
    public let hrvRemMeanMs: Double?
    public let hrDeepMeanBpm: Double?
    public let hrRemMeanBpm: Double?

    // gold_sleep_cycles_and_naps
    public let nCompleteCycles: Int?
    public let earlyC1C2DeepMin: Double?
    public let lateC3C5RemMin: Double?
    public let hasNap: Bool
    public let napCount: Int?
    public let napStagedMin: Double?
    public let napUnspecifiedMin: Double?
    public let napHrMean: Double?
    public let napHrvMean: Double?

    // gold_stage_transitions_stp
    public let markovEntropyRate: Double?
    public let transitionsN: Int?

    // gold_travel_jetlag
    public let isTravelAway: Bool
    public let isPostReturnWindow: Bool
    public let daysSinceReturn: Int?
    public let tripId: String?
    public let tripDestination: String?
    public let tripDirection: String?
    public let tzDeltaFromSfHr: Double?

    // gold_regimes
    public let regimeId: Int?
    public let regimeLabel: String?
    public let isStrainTrough: Bool
    public let troughEpisodeId: String?

    // gold_kronauer_circadian
    public let isGapPropagated: Bool
    public let cbtMinHr: Double?
    public let pdlmoHr: Double?
    public let oscillatorAmplitude: Double?
    public let pdlmoShift1dMin: Double?
    public let phaseAngleOnsetHr: Double?
    public let phaseAngleMidpointHr: Double?

    // gold_v8_sri_prewake
    public let sri7dMain: Double?
    public let sri14dMain: Double?
    public let prewakeHrSlope60m: Double?
    public let lemursNadirBinPct: Double?
    public let lastStageBeforeWake: String?

    // gold_v8_saturation_cv
    public let isBelow50bpmNadir: Bool
    public let lnRmssdCv7d: Double?
    public let rmssdCvQuadrant: String?

    // gold_v8_sport_impulse_forecast
    public let sportPrimaryLag0: String?
    public let runTrimpLag0: Double?
    public let trackTrimpLag0: Double?
    public let swimTrimpLag0: Double?
    public let cycleTrimpLag0: Double?
    public let lag0TrimpClean: Double?
    public let lag0TrimmedActiveHr: Double?
    public let predNnHrRidgeExp: Double?
    public let predNnHrRidgeOnsetExp: Double?

    // gold_v9_ml_crash_and_twins
    public let dailyTrimp: Double?
    public let banisterCtl42d: Double?
    public let banisterAtl7d: Double?
    public let banisterTsbStd: Double?
    public let hrvRmssdDiff7d: Double?
    public let trimp3d: Double?
    public let trimp7d: Double?
    public let cycleTrimp3d: Double?
    public let oofProbStrain3dLr2: Double?
    public let oofProbOnset7dLrParsim: Double?
    public let bocpdCpProb: Double?
    public let hmmOnlineStrainProb: Double?

    // gold_cpd_metrics
    public let mistimingHr: Double?
    public let irregularityHr: Double?
    public let cpdHr: Double?
    public let absMistimingHr: Double?

    // gold_daily_model_matrix
    public let lag0WorkoutCount: Int?
    public let lag0TrimpExp: Double?
    public let lag0HasOpenWaterSwim: Bool
    public let lag0HasRoadCycling: Bool
    public let lag0HasTrackRun: Bool
    public let lag0LastWorkoutEndUtc: Int64?
    public let hoursWorkoutEndToSleep: Double?
    public let nextWorkoutId: String?
    public let nextWorkoutModality: String?
    public let nextAerobicDecouplingPct: Double?
    public let nextStanceTimeDriftPct: Double?
}

public struct NightIntradayBundle: Sendable, Equatable {
    public let bioDate: String
    public let sleepSegments: [SleepSegmentRecord]
    public let sleepStageBlocks: [SleepStageBlockRecord]
    public let overnightHR: [IntradayHRSample]
    public let overnightHRV: [IntradayHRVSample]
    public let stressWindow: [IntradayStressSample]

    public init(
        bioDate: String,
        sleepSegments: [SleepSegmentRecord],
        sleepStageBlocks: [SleepStageBlockRecord],
        overnightHR: [IntradayHRSample],
        overnightHRV: [IntradayHRVSample],
        stressWindow: [IntradayStressSample]
    ) {
        self.bioDate = bioDate
        self.sleepSegments = sleepSegments
        self.sleepStageBlocks = sleepStageBlocks
        self.overnightHR = overnightHR
        self.overnightHRV = overnightHRV
        self.stressWindow = stressWindow
    }
}

public struct WorkoutSummaryRow: Codable, Sendable, Equatable, Identifiable {
    public var id: String { workoutId }

    public let workoutId: String
    public let sport: String
    public let subSport: String
    public let modality: String
    public let locationName: String?
    public let sportTypeCode: Int?
    public let startUtcEpoch: Int64
    public let endUtcEpoch: Int64
    public let tzOffsetMin: Int
    public let localDate: String
    public let targetSleepBioDate: String?
    public let localStartHr: Double?
    public let localEndHr: Double?
    public let durationSec: Double
    public let elapsedSec: Double?
    public let distanceM: Double?
    public let caloriesKcal: Double?
    public let totalAscentM: Double?
    public let totalDescentM: Double?
    public let avgHrBpm: Double?
    public let maxHrBpm: Double?
    public let minHrBpm: Double?
    public let z1Z2Sec: Double?
    public let z3Sec: Double?
    public let z4Z5Sec: Double?
    public let trimpExp: Double?
    public let avgSpeedMps: Double?
    public let avgEffortPaceMps: Double?
    public let avgPowerW: Double?
    public let avgCadence: Double?
    public let efficiencyFactor: Double?
    public let efficiencyMetric: String?
    public let aerobicDecouplingPct: Double?
    public let avgStanceTimeMs: Double?
    public let stanceTimeDriftPct: Double?
    public let avgVerticalOscMm: Double?
    public let avgVerticalRatioPct: Double?
    public let avgStepLengthMm: Double?
    public let isOutdoor: Bool
    public let startLat: Double?
    public let startLon: Double?
    public let avgTempC: Double?
    public let minRecordTempC: Double?
    public let solarElevationDeg: Double?
    public let outdoorDaylightMin: Double?
    public let coldWaterDose: Double?
    public let recordCount: Int
    public let parseWarnings: Int

    // Joined workout_gps_polylines
    public let polyline5: String?
    public let gpsBbox: GPSBoundingBox?

    // Joined gold_v8_workout_kinetics
    public let hrStartBpm: Double?
    public let hrDeltaFirst180sBpm: Double?
    public let tauOnSec: Double?
    public let hrr60CleanBpm: Double?
    public let runEffGapEf: Double?
    public let swimEffTempAdj: Double?
    public let cycleEffElevAdj: Double?
    public let sportEffZscore: Double?

    // Joined gold_v9_activity_deep_dive
    public let pctHrmax: Double?
    public let z1Z2Pct: Double?
    public let z3Pct: Double?
    public let z4Z5Pct: Double?
    public let intensityClass: String?
    public let hasRunningBiomech: Bool
    public let gctMeanMs: Double?
    public let gctFirst25Ms: Double?
    public let gctLast25Ms: Double?
    public let gctDriftPct: Double?
    public let dutyFactorMean: Double?
    public let dutyFactorDriftPct: Double?
    public let kVertMorinMean: Double?
    public let kVertMorinDriftPct: Double?
    public let kVertObsMean: Double?
    public let kVertObsDriftPct: Double?
    public let cadenceSpmMean: Double?
    public let cadenceDriftPct: Double?
    public let swimDpsMPerCycle: Double?
    public let swimStrokeRateCpm: Double?
    public let swimWaterTempC: Double?
}

public struct PriorNightSleepJoin: Codable, Sendable, Equatable {
    public let bioDate: String
    public let hoursSinceWake: Double
    public let nnHrBpm: Double?
    public let isBelow50bpmSaturation: Bool
    public let hrHrvAntiphaseR: Double?
    public let seesawState: SeesawState?
    public let lemursNadirBinPct: Double?
    public let hrvZscore28d: Double?
    public let sleepDebt3dMin: Double?
    public let isPostReturnWindow: Bool

    public init(
        bioDate: String,
        hoursSinceWake: Double,
        nnHrBpm: Double?,
        isBelow50bpmSaturation: Bool,
        hrHrvAntiphaseR: Double?,
        seesawState: SeesawState?,
        lemursNadirBinPct: Double?,
        hrvZscore28d: Double?,
        sleepDebt3dMin: Double?,
        isPostReturnWindow: Bool
    ) {
        self.bioDate = bioDate
        self.hoursSinceWake = hoursSinceWake
        self.nnHrBpm = nnHrBpm
        self.isBelow50bpmSaturation = isBelow50bpmSaturation
        self.hrHrvAntiphaseR = hrHrvAntiphaseR
        self.seesawState = seesawState
        self.lemursNadirBinPct = lemursNadirBinPct
        self.hrvZscore28d = hrvZscore28d
        self.sleepDebt3dMin = sleepDebt3dMin
        self.isPostReturnWindow = isPostReturnWindow
    }
}

public struct WorkoutInspectionRecord: Sendable, Equatable {
    public let summary: WorkoutSummaryRow
    public let telemetry1Hz: Telemetry1HzSeries?
    public let priorNight: PriorNightSleepJoin?

    public init(
        summary: WorkoutSummaryRow,
        telemetry1Hz: Telemetry1HzSeries?,
        priorNight: PriorNightSleepJoin?
    ) {
        self.summary = summary
        self.telemetry1Hz = telemetry1Hz
        self.priorNight = priorNight
    }
}

public struct ActogramSwimMarker: Codable, Sendable, Equatable {
    public let workoutId: String
    public let localStartHr: Double
    public let durationMin: Double
    public let waterTempC: Double?

    public init(workoutId: String, localStartHr: Double, durationMin: Double, waterTempC: Double?) {
        self.workoutId = workoutId
        self.localStartHr = localStartHr
        self.durationMin = durationMin
        self.waterTempC = waterTempC
    }
}

public struct ActogramDayRow: Codable, Sendable, Equatable, Identifiable {
    public var id: String { bioDate }

    public let bioDate: String
    public let hasMainSleep: Bool
    public let tzOffsetMin: Int
    public let sleepOnsetLocalHr: Double?
    public let sleepOffsetLocalHr: Double?
    public let pdlmoHr: Double?
    public let lateC3C5RemMin: Double?
    public let deepMin: Double?
    public let isTravelAway: Bool
    public let isPostReturnWindow: Bool
    public let tripDestination: String?
    public let sleepBlocks: [SleepStageBlockRecord]
    public let morningBaySwims: [ActogramSwimMarker]
}

// MARK: - Silver Upsert Records

public struct SleepDailySummaryRecord: Codable, Sendable, Equatable {
    public let bioDate: String
    public let corosWakeDate: String
    public let sleepScore: Double?
    public let dailySleepMin: Double?
    public let mainSleepAsleepMin: Double?
    public let mainSleepPeriodMin: Double?
    public let napTotalMin: Double?
    public let deepPct: Double?
    public let lightPct: Double?
    public let remPct: Double?
    public let awakePct: Double?
    public let awakeMin: Double?
    public let awakeCount: Int?
    public let deepMinReported: Double?
    public let lightMinReported: Double?
    public let remMinReported: Double?
    public let hrvAvgReportedMs: Double?
    public let hrvEvaluation: String?
    public let hrvRangeLoMs: Double?
    public let hrvRangeHiMs: Double?
    public let hrvBaselineMs: Double?
    public let sleepHrAvgBpm: Double?
    public let sleepHrMinBpm: Double?
    public let sleepHrMaxBpm: Double?
    public let isSplitMainSleep: Bool
    public let mainSegmentCount: Int
    public let napSegmentCount: Int
    public let source: String

    public init(
        bioDate: String,
        corosWakeDate: String,
        sleepScore: Double? = nil,
        dailySleepMin: Double? = nil,
        mainSleepAsleepMin: Double? = nil,
        mainSleepPeriodMin: Double? = nil,
        napTotalMin: Double? = nil,
        deepPct: Double? = nil,
        lightPct: Double? = nil,
        remPct: Double? = nil,
        awakePct: Double? = nil,
        awakeMin: Double? = nil,
        awakeCount: Int? = nil,
        deepMinReported: Double? = nil,
        lightMinReported: Double? = nil,
        remMinReported: Double? = nil,
        hrvAvgReportedMs: Double? = nil,
        hrvEvaluation: String? = nil,
        hrvRangeLoMs: Double? = nil,
        hrvRangeHiMs: Double? = nil,
        hrvBaselineMs: Double? = nil,
        sleepHrAvgBpm: Double? = nil,
        sleepHrMinBpm: Double? = nil,
        sleepHrMaxBpm: Double? = nil,
        isSplitMainSleep: Bool = false,
        mainSegmentCount: Int = 0,
        napSegmentCount: Int = 0,
        source: String = "mcp_live"
    ) {
        self.bioDate = bioDate
        self.corosWakeDate = corosWakeDate
        self.sleepScore = sleepScore.finiteOrNil
        self.dailySleepMin = dailySleepMin.finiteOrNil
        self.mainSleepAsleepMin = mainSleepAsleepMin.finiteOrNil
        self.mainSleepPeriodMin = mainSleepPeriodMin.finiteOrNil
        self.napTotalMin = napTotalMin.finiteOrNil
        self.deepPct = deepPct.finiteOrNil
        self.lightPct = lightPct.finiteOrNil
        self.remPct = remPct.finiteOrNil
        self.awakePct = awakePct.finiteOrNil
        self.awakeMin = awakeMin.finiteOrNil
        self.awakeCount = awakeCount
        self.deepMinReported = deepMinReported.finiteOrNil
        self.lightMinReported = lightMinReported.finiteOrNil
        self.remMinReported = remMinReported.finiteOrNil
        self.hrvAvgReportedMs = hrvAvgReportedMs.finiteOrNil
        self.hrvEvaluation = hrvEvaluation
        self.hrvRangeLoMs = hrvRangeLoMs.finiteOrNil
        self.hrvRangeHiMs = hrvRangeHiMs.finiteOrNil
        self.hrvBaselineMs = hrvBaselineMs.finiteOrNil
        self.sleepHrAvgBpm = sleepHrAvgBpm.finiteOrNil
        self.sleepHrMinBpm = sleepHrMinBpm.finiteOrNil
        self.sleepHrMaxBpm = sleepHrMaxBpm.finiteOrNil
        self.isSplitMainSleep = isSplitMainSleep
        self.mainSegmentCount = mainSegmentCount
        self.napSegmentCount = napSegmentCount
        self.source = source
    }
}

public struct DailyHealthRecord: Codable, Sendable, Equatable {
    public let calendarDate: String
    public let steps: Int?
    public let caloriesKcal: Double?
    public let exerciseMin: Double?
    public let avgStress: Double?
    public let avgHrBpm: Double?
    public let minHrBpm: Double?
    public let maxHrBpm: Double?
    public let restingHrBpm: Double?
    public let sleepHrAvgBpm: Double?
    public let sleepHrMinBpm: Double?
    public let sleepHrMaxBpm: Double?
    public let source: String

    public init(
        calendarDate: String,
        steps: Int? = nil,
        caloriesKcal: Double? = nil,
        exerciseMin: Double? = nil,
        avgStress: Double? = nil,
        avgHrBpm: Double? = nil,
        minHrBpm: Double? = nil,
        maxHrBpm: Double? = nil,
        restingHrBpm: Double? = nil,
        sleepHrAvgBpm: Double? = nil,
        sleepHrMinBpm: Double? = nil,
        sleepHrMaxBpm: Double? = nil,
        source: String = "mcp_live"
    ) {
        self.calendarDate = calendarDate
        self.steps = steps
        self.caloriesKcal = caloriesKcal.finiteOrNil
        self.exerciseMin = exerciseMin.finiteOrNil
        self.avgStress = avgStress.finiteOrNil
        self.avgHrBpm = avgHrBpm.finiteOrNil
        self.minHrBpm = minHrBpm.finiteOrNil
        self.maxHrBpm = maxHrBpm.finiteOrNil
        self.restingHrBpm = restingHrBpm.finiteOrNil
        self.sleepHrAvgBpm = sleepHrAvgBpm.finiteOrNil
        self.sleepHrMinBpm = sleepHrMinBpm.finiteOrNil
        self.sleepHrMaxBpm = sleepHrMaxBpm.finiteOrNil
        self.source = source
    }
}

public struct TrainingLoadDailyRecord: Codable, Sendable, Equatable {
    public let calendarDate: String
    public let comment: String?
    public let shortTermLoad: Double?
    public let longTermLoad: Double?
    public let loadRatio: Double?
    public let recoveryPct: Double?
    public let recoveryLevel: String?
    public let estFullRecoveryHr: Double?
    public let source: String

    public init(
        calendarDate: String,
        comment: String? = nil,
        shortTermLoad: Double? = nil,
        longTermLoad: Double? = nil,
        loadRatio: Double? = nil,
        recoveryPct: Double? = nil,
        recoveryLevel: String? = nil,
        estFullRecoveryHr: Double? = nil,
        source: String = "mcp_live"
    ) {
        self.calendarDate = calendarDate
        self.comment = comment
        self.shortTermLoad = shortTermLoad.finiteOrNil
        self.longTermLoad = longTermLoad.finiteOrNil
        self.loadRatio = loadRatio.finiteOrNil
        self.recoveryPct = recoveryPct.finiteOrNil
        self.recoveryLevel = recoveryLevel
        self.estFullRecoveryHr = estFullRecoveryHr.finiteOrNil
        self.source = source
    }
}

public struct WorkoutUpsertRecord: Sendable, Equatable {
    public let workoutId: String
    public let fitPath: String?
    public let sport: String
    public let subSport: String
    public let modality: String
    public let locationName: String?
    public let sportTypeCode: Int?
    public let startUtcEpoch: Int64
    public let endUtcEpoch: Int64
    public let tzName: String?
    public let tzOffsetMin: Int
    public let localDate: String
    public let targetSleepBioDate: String?
    public let localStartHr: Double?
    public let localEndHr: Double?
    public let durationSec: Double
    public let elapsedSec: Double?
    public let distanceM: Double?
    public let caloriesKcal: Double?
    public let totalAscentM: Double?
    public let totalDescentM: Double?
    public let avgHrBpm: Double?
    public let maxHrBpm: Double?
    public let minHrBpm: Double?
    public let hrMaxCalibBpm: Double?
    public let hrRestCalibBpm: Double?
    public let z1Z2Sec: Double?
    public let z3Sec: Double?
    public let z4Z5Sec: Double?
    public let trimpExp: Double?
    public let avgSpeedMps: Double?
    public let avgEffortPaceMps: Double?
    public let avgPowerW: Double?
    public let avgCadence: Double?
    public let avgStanceTimeMs: Double?
    public let avgVerticalOscMm: Double?
    public let avgVerticalRatioPct: Double?
    public let avgStepLengthMm: Double?
    public let isOutdoor: Bool
    public let startLat: Double?
    public let startLon: Double?
    public let avgTempC: Double?
    public let minRecordTempC: Double?
    public let recordCount: Int
    public let parseWarnings: Int

    public init(
        workoutId: String,
        fitPath: String? = nil,
        sport: String,
        subSport: String,
        modality: String,
        locationName: String? = nil,
        sportTypeCode: Int? = nil,
        startUtcEpoch: Int64,
        endUtcEpoch: Int64,
        tzName: String? = nil,
        tzOffsetMin: Int,
        localDate: String,
        targetSleepBioDate: String? = nil,
        localStartHr: Double? = nil,
        localEndHr: Double? = nil,
        durationSec: Double,
        elapsedSec: Double? = nil,
        distanceM: Double? = nil,
        caloriesKcal: Double? = nil,
        totalAscentM: Double? = nil,
        totalDescentM: Double? = nil,
        avgHrBpm: Double? = nil,
        maxHrBpm: Double? = nil,
        minHrBpm: Double? = nil,
        hrMaxCalibBpm: Double? = nil,
        hrRestCalibBpm: Double? = nil,
        z1Z2Sec: Double? = nil,
        z3Sec: Double? = nil,
        z4Z5Sec: Double? = nil,
        trimpExp: Double? = nil,
        avgSpeedMps: Double? = nil,
        avgEffortPaceMps: Double? = nil,
        avgPowerW: Double? = nil,
        avgCadence: Double? = nil,
        avgStanceTimeMs: Double? = nil,
        avgVerticalOscMm: Double? = nil,
        avgVerticalRatioPct: Double? = nil,
        avgStepLengthMm: Double? = nil,
        isOutdoor: Bool,
        startLat: Double? = nil,
        startLon: Double? = nil,
        avgTempC: Double? = nil,
        minRecordTempC: Double? = nil,
        recordCount: Int,
        parseWarnings: Int
    ) {
        self.workoutId = workoutId
        self.fitPath = fitPath
        self.sport = sport
        self.subSport = subSport
        self.modality = modality
        self.locationName = locationName
        self.sportTypeCode = sportTypeCode
        self.startUtcEpoch = startUtcEpoch
        self.endUtcEpoch = endUtcEpoch
        self.tzName = tzName
        self.tzOffsetMin = tzOffsetMin
        self.localDate = localDate
        self.targetSleepBioDate = targetSleepBioDate
        self.localStartHr = localStartHr.finiteOrNil
        self.localEndHr = localEndHr.finiteOrNil
        self.durationSec = durationSec.isFinite ? durationSec : 0.0
        self.elapsedSec = elapsedSec.finiteOrNil
        self.distanceM = distanceM.finiteOrNil
        self.caloriesKcal = caloriesKcal.finiteOrNil
        self.totalAscentM = totalAscentM.finiteOrNil
        self.totalDescentM = totalDescentM.finiteOrNil
        self.avgHrBpm = avgHrBpm.finiteOrNil
        self.maxHrBpm = maxHrBpm.finiteOrNil
        self.minHrBpm = minHrBpm.finiteOrNil
        self.hrMaxCalibBpm = hrMaxCalibBpm.finiteOrNil
        self.hrRestCalibBpm = hrRestCalibBpm.finiteOrNil
        self.z1Z2Sec = z1Z2Sec.finiteOrNil
        self.z3Sec = z3Sec.finiteOrNil
        self.z4Z5Sec = z4Z5Sec.finiteOrNil
        self.trimpExp = trimpExp.finiteOrNil
        self.avgSpeedMps = avgSpeedMps.finiteOrNil
        self.avgEffortPaceMps = avgEffortPaceMps.finiteOrNil
        self.avgPowerW = avgPowerW.finiteOrNil
        self.avgCadence = avgCadence.finiteOrNil
        self.avgStanceTimeMs = avgStanceTimeMs.finiteOrNil
        self.avgVerticalOscMm = avgVerticalOscMm.finiteOrNil
        self.avgVerticalRatioPct = avgVerticalRatioPct.finiteOrNil
        self.avgStepLengthMm = avgStepLengthMm.finiteOrNil
        self.isOutdoor = isOutdoor
        self.startLat = startLat.finiteOrNil
        self.startLon = startLon.finiteOrNil
        self.avgTempC = avgTempC.finiteOrNil
        self.minRecordTempC = minRecordTempC.finiteOrNil
        self.recordCount = recordCount
        self.parseWarnings = parseWarnings
    }
}

// MARK: - CorosRepository

public final class CorosRepository: Sendable {
    public static let fitQuotaDailyLimit = 50
    private let dbManager: DatabaseManager

    public init(databaseManager: DatabaseManager) {
        self.dbManager = databaseManager
    }

    // MARK: - Model Registry & Causal Graph Spec

    public func fetchModelRegistry() async throws -> LockedModelRegistry {
        let rows: [String: String] = try await dbManager.read { db in
            let fetched = try Row.fetchAll(db, sql: "SELECT model_key, payload_json FROM model_registry")
            var map: [String: String] = [:]
            for r in fetched {
                if let k: String = r["model_key"], let v: String = r["payload_json"] {
                    map[k] = v
                }
            }
            return map
        }

        let fallback = LockedModelRegistry.defaultLocked
        guard !rows.isEmpty else { return fallback }

        let decoder = JSONDecoder()

        var hrMax = fallback.hrMaxBpm
        var hrRest = fallback.hrRestBpm
        var satKink = fallback.saturationKinkBpm
        if let raw = rows["hr_calibration"]?.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: raw) as? [String: Any] {
            if let v = obj["hr_max_bpm"] as? Double, v.isFinite { hrMax = v }
            if let v = obj["hr_rest_bpm"] as? Double, v.isFinite { hrRest = v }
            if let v = obj["saturation_kink_bpm"] as? Double, v.isFinite { satKink = v }
        }

        var kronSeed = fallback.kronauerSeedState
        if let raw = rows["kronauer_seed_state_2026_12_10"]?.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: raw) as? [String: Any] {
            let bioDate = (obj["seed_bio_date"] as? String) ?? fallback.kronauerSeedState.bioDate
            let x = (obj["x"] as? Double) ?? fallback.kronauerSeedState.x
            let xc = (obj["xc"] as? Double) ?? fallback.kronauerSeedState.xc
            let n = (obj["n"] as? Double) ?? fallback.kronauerSeedState.n
            let cbt = (obj["cbt_min_hr"] as? Double) ?? fallback.kronauerSeedState.cbtMinHr
            let pdlmo = (obj["pdlmo_hr"] as? Double) ?? fallback.kronauerSeedState.pdlmoHr
            let amp = (obj["oscillator_amplitude"] as? Double) ?? fallback.kronauerSeedState.oscillatorAmplitude
            let phiRef = (obj["phi_ref_hr"] as? Double) ?? fallback.kronauerSeedState.phiRefHr
            let pdlmoOff = (obj["pdlmo_offset_hr"] as? Double) ?? fallback.kronauerSeedState.pdlmoOffsetHr
            kronSeed = KronauerSeedState(
                bioDate: bioDate,
                x: x,
                xc: xc,
                n: n,
                cbtMinHr: cbt,
                pdlmoHr: pdlmo,
                oscillatorAmplitude: amp,
                phiRefHr: phiRef,
                pdlmoOffsetHr: pdlmoOff
            )
        }

        let lr2: LogisticModelWeights = rows["lr2_strain_3d"]
            .flatMap { $0.data(using: .utf8) }
            .flatMap { try? decoder.decode(LogisticModelWeights.self, from: $0) }
            ?? fallback.lr2Strain3d

        let lr5: LogisticModelWeights = rows["lr5_new_onset_3d"]
            .flatMap { $0.data(using: .utf8) }
            .flatMap { try? decoder.decode(LogisticModelWeights.self, from: $0) }
            ?? fallback.lr5NewOnset3d

        var lr5Threshold = fallback.lr5AlertThreshold
        var hybridRigid = fallback.hybridRigidityThresholdMs
        var hybridStress = fallback.hybridPostReturnStressThreshold
        if let raw = rows["lr5_new_onset_3d"]?.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: raw) as? [String: Any] {
            if let v = obj["alert_threshold"] as? Double, v.isFinite { lr5Threshold = v }
            if let rule = obj["hybrid_physics_rule"] as? [String: Any] {
                if let r = rule["hrv_rmssd_diff_7d_lt_ms"] as? Double, r.isFinite { hybridRigid = r }
                if let s = rule["post_return_and_stress_ge"] as? Double, s.isFinite { hybridStress = s }
            }
        }

        var prebedInt = fallback.nnHrPrebedIntercept
        var prebedW = fallback.nnHrPrebedWeights
        var prebedFb = fallback.nnHrPrebedFallbacks
        var prebedMae = fallback.nnHrPrebedMaeBandBpm
        var residSd = fallback.nnHrResidualSdBpm
        if let raw = rows["nn_hr_forecaster_prebed_5feat"]?.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: raw) as? [String: Any] {
            if let v = obj["intercept"] as? Double, v.isFinite { prebedInt = v }
            if let w = obj["weights"] as? [String: Double] { prebedW = w }
            if let fb = obj["fallbacks"] as? [String: Double] { prebedFb = fb }
            if let m = obj["mae_band_bpm"] as? Double, m.isFinite { prebedMae = m }
            if let sd = obj["residual_sd_bpm"] as? Double, sd.isFinite { residSd = sd }
        }

        var onsetInt = fallback.nnHrOnsetIntercept
        var onsetW = fallback.nnHrOnsetWeights
        var onsetMae = fallback.nnHrOnsetMaeBandBpm
        var cfW = fallback.counterfactual8FeatWeights
        if let raw = rows["nn_hr_forecaster_onset_6feat"]?.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: raw) as? [String: Any] {
            if let v = obj["intercept"] as? Double, v.isFinite { onsetInt = v }
            if let w = obj["weights"] as? [String: Double] { onsetW = w }
            if let m = obj["mae_band_bpm"] as? Double, m.isFinite { onsetMae = m }
            if let cf = obj["extended_8feat_counterfactual_weights"] as? [String: Double] { cfW = cf }
        }

        var freeDayRef = fallback.freeDayMidpointRefHr
        if let raw = rows["cpd_constants"]?.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: raw) as? [String: Any],
           let v = obj["free_day_midpoint_ref_hr"] as? Double, v.isFinite {
            freeDayRef = v
        }

        return LockedModelRegistry(
            schemaVersion: fallback.schemaVersion,
            seedCutoffBioDate: fallback.seedCutoffBioDate,
            hrMaxBpm: hrMax,
            hrRestBpm: hrRest,
            saturationKinkBpm: satKink,
            kronauerSeedState: kronSeed,
            lr2Strain3d: lr2,
            lr5NewOnset3d: lr5,
            lr5AlertThreshold: lr5Threshold,
            hybridRigidityThresholdMs: hybridRigid,
            hybridPostReturnStressThreshold: hybridStress,
            nnHrPrebedIntercept: prebedInt,
            nnHrPrebedWeights: prebedW,
            nnHrPrebedFallbacks: prebedFb,
            nnHrPrebedMaeBandBpm: prebedMae,
            nnHrResidualSdBpm: residSd,
            nnHrOnsetIntercept: onsetInt,
            nnHrOnsetWeights: onsetW,
            nnHrOnsetMaeBandBpm: onsetMae,
            counterfactual8FeatWeights: cfW,
            freeDayMidpointRefHr: freeDayRef
        )
    }

    public func fetchCausalGraphSpecJSON(specId: String = "coroslab_personal_dag_v9") async throws -> String? {
        try await dbManager.read { db in
            try String.fetchOne(
                db,
                sql: "SELECT payload_json FROM causal_graph_spec WHERE spec_id = ?",
                arguments: [specId]
            )
        }
    }

    // MARK: - Sync State & 50/Day FIT Quota Ledger

    public func getSyncStateText(key: String) async throws -> String? {
        try await dbManager.read { db in
            try String.fetchOne(db, sql: "SELECT value_text FROM sync_state WHERE key = ?", arguments: [key])
        }
    }

    public func getSyncStateBlob(key: String) async throws -> Data? {
        try await dbManager.read { db in
            try Data.fetchOne(db, sql: "SELECT value_blob FROM sync_state WHERE key = ?", arguments: [key])
        }
    }

    public func fetchAllSyncStateText() async throws -> [String: String] {
        try await dbManager.read { db in
            let rows = try Row.fetchAll(db, sql: "SELECT key, value_text FROM sync_state WHERE value_text IS NOT NULL")
            var out: [String: String] = [:]
            for r in rows {
                if let k: String = r["key"], let v: String = r["value_text"] {
                    out[k] = v
                }
            }
            return out
        }
    }

    public func setSyncState(key: String, text: String? = nil, blob: Data? = nil, nowEpoch: Int64? = nil) async throws {
        let ts = nowEpoch ?? Int64(Date().timeIntervalSince1970)
        try await dbManager.write { db in
            try db.execute(
                sql: """
                INSERT INTO sync_state (key, value_text, value_blob, updated_at_epoch)
                VALUES (?, ?, ?, ?)
                ON CONFLICT(key) DO UPDATE SET
                  value_text = excluded.value_text,
                  value_blob = excluded.value_blob,
                  updated_at_epoch = excluded.updated_at_epoch
                """,
                arguments: [key, text, blob, ts]
            )
        }
    }

    /// Checks whether the local 50/day `.FIT` download quota allows another request on `todayISO` (`YYYY-MM-DD`).
    public func canDownloadFit(todayISO: String) async throws -> Bool {
        let remaining = try await remainingFitQuota(todayISO: todayISO)
        return remaining > 0
    }

    public func remainingFitQuota(todayISO: String) async throws -> Int {
        try await dbManager.read { db in
            let storedDate = try String.fetchOne(
                db,
                sql: "SELECT value_text FROM sync_state WHERE key = 'daily_fit_quota_date'"
            )
            if storedDate != todayISO {
                return Self.fitQuotaDailyLimit
            }
            let usedStr = try String.fetchOne(
                db,
                sql: "SELECT value_text FROM sync_state WHERE key = 'daily_fit_quota_used'"
            )
            let used = Int(usedStr ?? "0") ?? 0
            return max(0, Self.fitQuotaDailyLimit - used)
        }
    }

    /// Atomically increments the local daily `.FIT` download counter. Returns the new count used today.
    @discardableResult
    public func recordFitDownload(todayISO: String, count: Int = 1) async throws -> Int {
        let nowEpoch = Int64(Date().timeIntervalSince1970)
        return try await dbManager.write { db in
            let storedDate = try String.fetchOne(
                db,
                sql: "SELECT value_text FROM sync_state WHERE key = 'daily_fit_quota_date'"
            )
            let currentUsed: Int
            if storedDate == todayISO {
                let s = try String.fetchOne(
                    db,
                    sql: "SELECT value_text FROM sync_state WHERE key = 'daily_fit_quota_used'"
                )
                currentUsed = Int(s ?? "0") ?? 0
            } else {
                currentUsed = 0
            }
            let nextUsed = currentUsed + count
            try db.execute(
                sql: """
                INSERT INTO sync_state (key, value_text, value_blob, updated_at_epoch)
                VALUES ('daily_fit_quota_date', ?, NULL, ?)
                ON CONFLICT(key) DO UPDATE SET value_text = excluded.value_text, updated_at_epoch = excluded.updated_at_epoch
                """,
                arguments: [todayISO, nowEpoch]
            )
            try db.execute(
                sql: """
                INSERT INTO sync_state (key, value_text, value_blob, updated_at_epoch)
                VALUES ('daily_fit_quota_used', ?, NULL, ?)
                ON CONFLICT(key) DO UPDATE SET value_text = excluded.value_text, updated_at_epoch = excluded.updated_at_epoch
                """,
                arguments: [String(nextUsed), nowEpoch]
            )
            return nextUsed
        }
    }

    // MARK: - DailyNightRow Queries

    private static let dailyNightSelectSQL = """
    SELECT
      nf.bio_date,
      nf.has_main_sleep,
      nf.is_split_main_sleep,
      nf.main_segment_count,
      nf.nap_segment_count,
      nf.main_start_utc,
      nf.main_end_utc,
      nf.tz_offset_min,
      nf.sleep_onset_local_hr,
      nf.sleep_offset_local_hr,
      nf.sleep_midpoint_local_hr,
      nf.main_sleep_asleep_min,
      nf.main_sleep_period_min,
      nf.nap_total_min,
      nf.sleep_efficiency_pct,
      nf.sleep_debt_1d_min,
      nf.sleep_debt_3d_min,
      nf.sleep_score,
      nf.deep_pct,
      nf.light_pct,
      nf.rem_pct,
      nf.awake_pct,
      nf.awake_min,
      nf.pre_sleep_stress_3h_mean,
      nf.onset_stress_60m_mean,
      nf.in_sleep_stress_mean,
      nf.in_sleep_hrv_mean,
      nf.hrv_zscore_28d,
      nf.wear_coverage_pct,

      ste.deep_min,
      ste.light_min,
      ste.rem_min,
      ste.awake_block_min,

      hn.has_overnight_hr,
      hn.hr_mean_bpm,
      hn.raw_min_hr_bpm,
      hn.nn_hr_bpm,
      hn.nn_hr_zscore_28d,
      hn.time_to_nadir_min,
      hn.time_to_nadir_pct,
      hn.hr_dip_slope_first_3h,
      hn.hammock_index,

      uw.hr_hrv_antiphase_r,
      uw.ultradian_hrv_period_min,
      uw.ultradian_hrv_power,
      uw.hrv_deep_mean_ms,
      uw.hrv_rem_mean_ms,
      uw.hr_deep_mean_bpm,
      uw.hr_rem_mean_bpm,

      sc.n_complete_cycles,
      sc.early_c1_c2_deep_min,
      sc.late_c3_c5_rem_min,
      sc.has_nap,
      sc.nap_count,
      sc.nap_staged_min,
      sc.nap_unspecified_min,
      sc.nap_hr_mean,
      sc.nap_hrv_mean,

      stp.markov_entropy_rate,
      stp.transitions_n,

      tj.is_travel_away,
      tj.is_post_return_window,
      tj.days_since_return,
      tj.trip_id,
      tj.trip_destination,
      tj.trip_direction,
      tj.tz_delta_from_sf_hr,

      rg.regime_id,
      rg.regime_label,
      rg.is_strain_trough,
      rg.trough_episode_id,

      kc.is_gap_propagated,
      kc.cbt_min_hr,
      kc.pdlmo_hr,
      kc.oscillator_amplitude,
      kc.pdlmo_shift_1d_min,
      kc.phase_angle_onset_hr,
      kc.phase_angle_midpoint_hr,

      sp.sri_7d_main,
      sp.sri_14d_main,
      sp.prewake_hr_slope_60m,
      sp.lemurs_nadir_bin_pct,
      sp.last_stage_before_wake,

      sv.is_below_50bpm_nadir,
      sv.ln_rmssd_cv_7d,
      sv.rmssd_cv_quadrant,

      sf.sport_primary_lag0,
      sf.run_trimp_lag0,
      sf.track_trimp_lag0,
      sf.swim_trimp_lag0,
      sf.cycle_trimp_lag0,
      sf.lag0_trimp_clean,
      sf.lag0_trimmed_active_hr,
      sf.pred_nn_hr_ridge_exp,
      sf.pred_nn_hr_ridge_onset_exp,

      ml.daily_trimp,
      ml.banister_ctl_42d,
      ml.banister_atl_7d,
      ml.banister_tsb_std,
      ml.hrv_rmssd_diff_7d,
      ml.trimp_3d,
      ml.trimp_7d,
      ml.cycle_trimp_3d,
      ml.oof_prob_strain3d_lr2,
      ml.oof_prob_onset7d_lr_parsim,
      ml.bocpd_cp_prob,
      ml.hmm_online_strain_prob,

      cpd.mistiming_hr,
      cpd.irregularity_hr,
      cpd.cpd_hr,
      cpd.abs_mistiming_hr,

      dm.lag0_workout_count,
      dm.lag0_trimp_exp,
      dm.lag0_has_open_water_swim,
      dm.lag0_has_road_cycling,
      dm.lag0_has_track_run,
      dm.lag0_last_workout_end_utc,
      dm.hours_workout_end_to_sleep,
      dm.next_workout_id,
      dm.next_workout_modality,
      dm.next_aerobic_decoupling_pct,
      dm.next_stance_time_drift_pct
    FROM gold_night_features nf
    LEFT JOIN gold_sleep_architecture_ste ste ON ste.bio_date = nf.bio_date
    LEFT JOIN gold_hr_nadir_kinetics hn ON hn.bio_date = nf.bio_date
    LEFT JOIN gold_ultradian_waves uw ON uw.bio_date = nf.bio_date
    LEFT JOIN gold_sleep_cycles_and_naps sc ON sc.bio_date = nf.bio_date
    LEFT JOIN gold_stage_transitions_stp stp ON stp.bio_date = nf.bio_date
    LEFT JOIN gold_travel_jetlag tj ON tj.bio_date = nf.bio_date
    LEFT JOIN gold_regimes rg ON rg.bio_date = nf.bio_date
    LEFT JOIN gold_kronauer_circadian kc ON kc.bio_date = nf.bio_date
    LEFT JOIN gold_v8_sri_prewake sp ON sp.bio_date = nf.bio_date
    LEFT JOIN gold_v8_saturation_cv sv ON sv.bio_date = nf.bio_date
    LEFT JOIN gold_v8_sport_impulse_forecast sf ON sf.bio_date = nf.bio_date
    LEFT JOIN gold_v9_ml_crash_and_twins ml ON ml.bio_date = nf.bio_date
    LEFT JOIN gold_cpd_metrics cpd ON cpd.bio_date = nf.bio_date
    LEFT JOIN gold_daily_model_matrix dm ON dm.bio_date = nf.bio_date
    """

    public func fetchLatestBioDate() async throws -> String? {
        try await dbManager.read { db in
            try String.fetchOne(db, sql: "SELECT MAX(bio_date) FROM gold_night_features")
        }
    }

    public func fetchDailyNight(bioDate: String) async throws -> DailyNightRow? {
        try await dbManager.read { db in
            guard let row = try Row.fetchOne(
                db,
                sql: Self.dailyNightSelectSQL + " WHERE nf.bio_date = ?",
                arguments: [bioDate]
            ) else {
                return nil
            }
            return Self.mapDailyNightRow(row)
        }
    }

    public func fetchTrailingDailyNights(limit: Int, endingAt: String? = nil) async throws -> [DailyNightRow] {
        try await dbManager.read { db in
            let rows: [Row]
            if let end = endingAt {
                rows = try Row.fetchAll(
                    db,
                    sql: """
                    SELECT * FROM (
                      \(Self.dailyNightSelectSQL)
                      WHERE nf.bio_date <= ?
                      ORDER BY nf.bio_date DESC
                      LIMIT ?
                    ) ORDER BY bio_date ASC
                    """,
                    arguments: [end, limit]
                )
            } else {
                rows = try Row.fetchAll(
                    db,
                    sql: """
                    SELECT * FROM (
                      \(Self.dailyNightSelectSQL)
                      ORDER BY nf.bio_date DESC
                      LIMIT ?
                    ) ORDER BY bio_date ASC
                    """,
                    arguments: [limit]
                )
            }
            return rows.map(Self.mapDailyNightRow)
        }
    }

    public func fetchAllDailyNights() async throws -> [DailyNightRow] {
        try await dbManager.read { db in
            let rows = try Row.fetchAll(
                db,
                sql: Self.dailyNightSelectSQL + " ORDER BY nf.bio_date ASC"
            )
            return rows.map(Self.mapDailyNightRow)
        }
    }

    // MARK: - Intraday Streams for a BioDate

    public func fetchSleepSegments(bioDate: String) async throws -> [SleepSegmentRecord] {
        try await dbManager.read { db in
            let rows = try Row.fetchAll(
                db,
                sql: "SELECT * FROM sleep_segments WHERE bio_date = ? ORDER BY start_utc ASC",
                arguments: [bioDate]
            )
            return rows.map(Self.mapSleepSegment)
        }
    }

    public func fetchSleepStageBlocks(bioDate: String) async throws -> [SleepStageBlockRecord] {
        try await dbManager.read { db in
            let rows = try Row.fetchAll(
                db,
                sql: "SELECT * FROM sleep_stage_blocks WHERE bio_date = ? ORDER BY start_utc ASC",
                arguments: [bioDate]
            )
            return rows.map(Self.mapSleepStageBlock)
        }
    }

    public func fetchOvernightHR(bioDate: String) async throws -> [IntradayHRSample] {
        try await dbManager.read { db in
            let segBounds = try Row.fetchOne(
                db,
                sql: """
                SELECT MIN(start_utc) AS s, MAX(end_utc) AS e
                FROM sleep_segments
                WHERE bio_date = ? AND segment_type = 'main'
                """,
                arguments: [bioDate]
            )
            var mainStart: Int64? = segBounds?["s"]
            var mainEnd: Int64? = segBounds?["e"]
            if mainStart == nil || mainEnd == nil {
                let blkBounds = try Row.fetchOne(
                    db,
                    sql: """
                    SELECT MIN(start_utc) AS s, MAX(end_utc) AS e
                    FROM sleep_stage_blocks
                    WHERE bio_date = ? AND is_staged_block = 1
                    """,
                    arguments: [bioDate]
                )
                mainStart = mainStart ?? blkBounds?["s"]
                mainEnd = mainEnd ?? blkBounds?["e"]
            }

            let rows: [Row]
            if let s = mainStart, let e = mainEnd, e > s {
                rows = try Row.fetchAll(
                    db,
                    sql: """
                    SELECT * FROM intraday_hr
                    WHERE (bio_date = ? AND context = 'overnight_sleep')
                       OR (ts_utc >= ? AND ts_utc <= ? AND context != 'workout')
                    ORDER BY ts_utc ASC
                    """,
                    arguments: [bioDate, s, e]
                )
            } else {
                rows = try Row.fetchAll(
                    db,
                    sql: """
                    SELECT * FROM intraday_hr
                    WHERE bio_date = ? AND context = 'overnight_sleep'
                    ORDER BY ts_utc ASC
                    """,
                    arguments: [bioDate]
                )
            }
            return rows.map(Self.mapIntradayHR)
        }
    }

    public func fetchIntradayHRV(startUtc: Int64, endUtc: Int64) async throws -> [IntradayHRVSample] {
        try await dbManager.read { db in
            let rows = try Row.fetchAll(
                db,
                sql: """
                SELECT * FROM intraday_hrv
                WHERE ts_utc >= ? AND ts_utc <= ?
                ORDER BY ts_utc ASC
                """,
                arguments: [startUtc, endUtc]
            )
            return rows.map(Self.mapIntradayHRV)
        }
    }

    public func fetchIntradayStress(startUtc: Int64, endUtc: Int64) async throws -> [IntradayStressSample] {
        try await dbManager.read { db in
            let rows = try Row.fetchAll(
                db,
                sql: """
                SELECT * FROM intraday_stress
                WHERE ts_utc >= ? AND ts_utc <= ?
                ORDER BY ts_utc ASC
                """,
                arguments: [startUtc, endUtc]
            )
            return rows.map(Self.mapIntradayStress)
        }
    }

    /// Fetches all 5 intraday streams for a `bioDate`, interval-joining HRV to `[mainStart, mainEnd]`
    /// and stress to `[mainStart - 3h, mainEnd]`.
    public func fetchNightIntradayBundle(bioDate: String) async throws -> NightIntradayBundle {
        try await dbManager.read { db in
            let segRows = try Row.fetchAll(
                db,
                sql: "SELECT * FROM sleep_segments WHERE bio_date = ? ORDER BY start_utc ASC",
                arguments: [bioDate]
            )
            let segments = segRows.map(Self.mapSleepSegment)

            let blockRows = try Row.fetchAll(
                db,
                sql: "SELECT * FROM sleep_stage_blocks WHERE bio_date = ? ORDER BY start_utc ASC",
                arguments: [bioDate]
            )
            let blocks = blockRows.map(Self.mapSleepStageBlock)

            let mainSegs = segments.filter { $0.segmentType == "main" }
            let stagedBlocks = blocks.filter(\.isStagedBlock)
            let mainStart = mainSegs.map(\.startUtcEpoch).min() ?? stagedBlocks.map(\.startUtcEpoch).min()
            let mainEnd = mainSegs.map(\.endUtcEpoch).max() ?? stagedBlocks.map(\.endUtcEpoch).max()

            let hrRows: [Row]
            if let s = mainStart, let e = mainEnd, e > s {
                hrRows = try Row.fetchAll(
                    db,
                    sql: """
                    SELECT * FROM intraday_hr
                    WHERE (bio_date = ? AND context = 'overnight_sleep')
                       OR (ts_utc >= ? AND ts_utc <= ? AND context != 'workout')
                    ORDER BY ts_utc ASC
                    """,
                    arguments: [bioDate, s, e]
                )
            } else {
                hrRows = try Row.fetchAll(
                    db,
                    sql: """
                    SELECT * FROM intraday_hr
                    WHERE bio_date = ? AND context = 'overnight_sleep'
                    ORDER BY ts_utc ASC
                    """,
                    arguments: [bioDate]
                )
            }
            let hr = hrRows.map(Self.mapIntradayHR)

            let hrv: [IntradayHRVSample]
            let stress: [IntradayStressSample]
            if let s = mainStart, let e = mainEnd {
                let hrvRows = try Row.fetchAll(
                    db,
                    sql: "SELECT * FROM intraday_hrv WHERE ts_utc >= ? AND ts_utc <= ? ORDER BY ts_utc ASC",
                    arguments: [s, e]
                )
                hrv = hrvRows.map(Self.mapIntradayHRV)

                let stressRows = try Row.fetchAll(
                    db,
                    sql: "SELECT * FROM intraday_stress WHERE ts_utc >= ? AND ts_utc <= ? ORDER BY ts_utc ASC",
                    arguments: [s - 10_800, e]
                )
                stress = stressRows.map(Self.mapIntradayStress)
            } else {
                hrv = []
                stress = []
            }

            return NightIntradayBundle(
                bioDate: bioDate,
                sleepSegments: segments,
                sleepStageBlocks: blocks,
                overnightHR: hr,
                overnightHRV: hrv,
                stressWindow: stress
            )
        }
    }

    // MARK: - Workouts, 1-Hz Decoded Telemetry & Prior-Night Join

    private static let workoutSummarySelectSQL = """
    SELECT
      w.*,
      g.polyline5,
      g.bbox_min_lat,
      g.bbox_max_lat,
      g.bbox_min_lon,
      g.bbox_max_lon,
      vk.hr_start_bpm,
      vk.hr_delta_first_180s_bpm,
      vk.tau_on_sec,
      vk.hrr60_clean_bpm,
      vk.run_eff_gap_ef,
      vk.swim_eff_temp_adj,
      vk.cycle_eff_elev_adj,
      vk.sport_eff_zscore,
      vd.pct_hrmax,
      vd.z1_z2_pct,
      vd.z3_pct,
      vd.z4_z5_pct,
      vd.intensity_class,
      vd.has_running_biomech,
      vd.gct_mean_ms,
      vd.gct_first25_ms,
      vd.gct_last25_ms,
      vd.gct_drift_pct,
      vd.duty_factor_mean,
      vd.duty_factor_drift_pct,
      vd.k_vert_morin_mean,
      vd.k_vert_morin_drift_pct,
      vd.k_vert_obs_mean,
      vd.k_vert_obs_drift_pct,
      vd.cadence_spm_mean,
      vd.cadence_drift_pct,
      vd.swim_dps_m_per_cycle,
      vd.swim_stroke_rate_cpm,
      vd.swim_water_temp_c
    FROM workouts w
    LEFT JOIN workout_gps_polylines g ON g.workout_id = w.workout_id
    LEFT JOIN gold_v8_workout_kinetics vk ON vk.workout_id = w.workout_id
    LEFT JOIN gold_v9_activity_deep_dive vd ON vd.workout_id = w.workout_id
    """

    public func hasWorkout(id: String) async throws -> Bool {
        try await dbManager.read { db in
            let exists = try Int.fetchOne(
                db,
                sql: "SELECT 1 FROM workouts WHERE workout_id = ? LIMIT 1",
                arguments: [id]
            )
            return exists != nil
        }
    }

    public func hasWorkout(endingNearEpoch epoch: Int64, toleranceSeconds: Int64 = 300) async throws -> Bool {
        try await dbManager.read { db in
            let exists = try Int.fetchOne(
                db,
                sql: "SELECT 1 FROM workouts WHERE ABS(end_utc - ?) <= ? LIMIT 1",
                arguments: [epoch, toleranceSeconds]
            )
            return exists != nil
        }
    }

    public func fetchWorkouts(subSport: String? = nil, limit: Int? = nil) async throws -> [WorkoutSummaryRow] {
        try await dbManager.read { db in
            var sql = Self.workoutSummarySelectSQL
            var args: [any DatabaseValueConvertible] = []
            if let ss = subSport {
                sql += " WHERE w.sub_sport = ?"
                args.append(ss)
            }
            sql += " ORDER BY w.start_utc DESC"
            if let lim = limit {
                sql += " LIMIT ?"
                args.append(lim)
            }
            let rows = try Row.fetchAll(db, sql: sql, arguments: StatementArguments(args))
            return rows.map(Self.mapWorkoutSummaryRow)
        }
    }

    public func fetchWorkoutSummary(workoutId: String) async throws -> WorkoutSummaryRow? {
        try await dbManager.read { db in
            guard let row = try Row.fetchOne(
                db,
                sql: Self.workoutSummarySelectSQL + " WHERE w.workout_id = ?",
                arguments: [workoutId]
            ) else {
                return nil
            }
            return Self.mapWorkoutSummaryRow(row)
        }
    }

    public func fetchWorkoutTelemetry1Hz(workoutId: String) async throws -> Telemetry1HzSeries? {
        let rawRow: (Int, String, Data)? = try await dbManager.read { db in
            guard let row = try Row.fetchOne(
                db,
                sql: "SELECT raw_byte_length, codec, blob FROM workout_telemetry_1hz WHERE workout_id = ?",
                arguments: [workoutId]
            ) else {
                return nil
            }
            let rawLen: Int = row["raw_byte_length"]
            let codec: String = row["codec"]
            let blob: Data = row["blob"]
            return (rawLen, codec, blob)
        }
        guard let (rawLen, codec, blob) = rawRow else { return nil }
        return try Telemetry1HzCodec.decode(blob: blob, expectedRawByteLength: rawLen, codec: codec)
    }

    /// Strict causal prior-night sleep join: `bio_date == workout.local_date`, `has_main_sleep == 1`,
    /// and `workout.start_utc >= main_end_utc` (never joins future nights).
    public func fetchPriorNightForWorkout(_ workout: WorkoutSummaryRow) async throws -> PriorNightSleepJoin? {
        try await dbManager.read { db in
            guard let row = try Row.fetchOne(
                db,
                sql: """
                SELECT
                  nf.bio_date,
                  nf.has_main_sleep,
                  nf.main_end_utc,
                  nf.sleep_debt_3d_min,
                  nf.hrv_zscore_28d,
                  hn.nn_hr_bpm,
                  uw.hr_hrv_antiphase_r,
                  sp.lemurs_nadir_bin_pct,
                  tj.is_post_return_window
                FROM gold_night_features nf
                LEFT JOIN gold_hr_nadir_kinetics hn ON hn.bio_date = nf.bio_date
                LEFT JOIN gold_ultradian_waves uw ON uw.bio_date = nf.bio_date
                LEFT JOIN gold_v8_sri_prewake sp ON sp.bio_date = nf.bio_date
                LEFT JOIN gold_travel_jetlag tj ON tj.bio_date = nf.bio_date
                WHERE nf.bio_date = ?
                """,
                arguments: [workout.localDate]
            ) else {
                return nil
            }

            let hasMain: Bool = (row["has_main_sleep"] as Int? ?? 0) != 0
            guard hasMain, let mainEnd: Int64 = row["main_end_utc"], workout.startUtcEpoch >= mainEnd else {
                return nil
            }
            let hoursSinceWake = Double(workout.startUtcEpoch - mainEnd) / 3600.0
            let nnHr: Double? = row["nn_hr_bpm"]
            let antiR: Double? = row["hr_hrv_antiphase_r"]
            return PriorNightSleepJoin(
                bioDate: row["bio_date"],
                hoursSinceWake: hoursSinceWake,
                nnHrBpm: nnHr.finiteOrNil,
                isBelow50bpmSaturation: (nnHr.finiteOrNil ?? .infinity) < 50.0,
                hrHrvAntiphaseR: antiR.finiteOrNil,
                seesawState: SeesawState.classify(antiphaseR: antiR),
                lemursNadirBinPct: (row["lemurs_nadir_bin_pct"] as Double?).finiteOrNil,
                hrvZscore28d: (row["hrv_zscore_28d"] as Double?).finiteOrNil,
                sleepDebt3dMin: (row["sleep_debt_3d_min"] as Double?).finiteOrNil,
                isPostReturnWindow: (row["is_post_return_window"] as Int? ?? 0) != 0
            )
        }
    }

    public func fetchWorkoutInspection(workoutId: String) async throws -> WorkoutInspectionRecord? {
        guard let summary = try await fetchWorkoutSummary(workoutId: workoutId) else { return nil }
        async let telemetry = fetchWorkoutTelemetry1Hz(workoutId: workoutId)
        async let priorNight = fetchPriorNightForWorkout(summary)
        return try await WorkoutInspectionRecord(summary: summary, telemetry1Hz: telemetry, priorNight: priorNight)
    }

    // MARK: - 21-Day Actogram Rows

    public func fetchActogramRows(days: Int = 21, endingAt: String? = nil) async throws -> [ActogramDayRow] {
        try await dbManager.read { db in
            let nightRows: [Row]
            if let end = endingAt {
                nightRows = try Row.fetchAll(
                    db,
                    sql: """
                    SELECT * FROM (
                      SELECT
                        nf.bio_date, nf.has_main_sleep, nf.tz_offset_min,
                        nf.sleep_onset_local_hr, nf.sleep_offset_local_hr,
                        kc.pdlmo_hr, sc.late_c3_c5_rem_min, ste.deep_min,
                        tj.is_travel_away, tj.is_post_return_window, tj.trip_destination
                      FROM gold_night_features nf
                      LEFT JOIN gold_kronauer_circadian kc ON kc.bio_date = nf.bio_date
                      LEFT JOIN gold_sleep_cycles_and_naps sc ON sc.bio_date = nf.bio_date
                      LEFT JOIN gold_sleep_architecture_ste ste ON ste.bio_date = nf.bio_date
                      LEFT JOIN gold_travel_jetlag tj ON tj.bio_date = nf.bio_date
                      WHERE nf.bio_date <= ?
                      ORDER BY nf.bio_date DESC
                      LIMIT ?
                    ) ORDER BY bio_date ASC
                    """,
                    arguments: [end, days]
                )
            } else {
                nightRows = try Row.fetchAll(
                    db,
                    sql: """
                    SELECT * FROM (
                      SELECT
                        nf.bio_date, nf.has_main_sleep, nf.tz_offset_min,
                        nf.sleep_onset_local_hr, nf.sleep_offset_local_hr,
                        kc.pdlmo_hr, sc.late_c3_c5_rem_min, ste.deep_min,
                        tj.is_travel_away, tj.is_post_return_window, tj.trip_destination
                      FROM gold_night_features nf
                      LEFT JOIN gold_kronauer_circadian kc ON kc.bio_date = nf.bio_date
                      LEFT JOIN gold_sleep_cycles_and_naps sc ON sc.bio_date = nf.bio_date
                      LEFT JOIN gold_sleep_architecture_ste ste ON ste.bio_date = nf.bio_date
                      LEFT JOIN gold_travel_jetlag tj ON tj.bio_date = nf.bio_date
                      ORDER BY nf.bio_date DESC
                      LIMIT ?
                    ) ORDER BY bio_date ASC
                    """,
                    arguments: [days]
                )
            }

            guard let firstDate: String = nightRows.first?["bio_date"],
                  let lastDate: String = nightRows.last?["bio_date"]
            else {
                return []
            }

            let blockRows = try Row.fetchAll(
                db,
                sql: """
                SELECT * FROM sleep_stage_blocks
                WHERE bio_date >= ? AND bio_date <= ?
                ORDER BY bio_date ASC, start_utc ASC
                """,
                arguments: [firstDate, lastDate]
            )
            var blocksByDate: [String: [SleepStageBlockRecord]] = [:]
            for r in blockRows {
                let b = Self.mapSleepStageBlock(r)
                blocksByDate[b.bioDate, default: []].append(b)
            }

            let swimRows = try Row.fetchAll(
                db,
                sql: """
                SELECT workout_id, local_date, local_start_hr, duration_sec, avg_temp_c, min_record_temp_c
                FROM workouts
                WHERE sub_sport = 'open_water_swim'
                  AND local_date >= ? AND local_date <= ?
                  AND (local_start_hr IS NULL OR local_start_hr < 12.0)
                ORDER BY start_utc ASC
                """,
                arguments: [firstDate, lastDate]
            )
            var swimsByDate: [String: [ActogramSwimMarker]] = [:]
            for r in swimRows {
                guard let ld: String = r["local_date"] else { continue }
                let marker = ActogramSwimMarker(
                    workoutId: r["workout_id"],
                    localStartHr: (r["local_start_hr"] as Double?).finiteOrNil ?? 7.5,
                    durationMin: ((r["duration_sec"] as Double?).finiteOrNil ?? 0.0) / 60.0,
                    waterTempC: (r["min_record_temp_c"] as Double?).finiteOrNil ?? (r["avg_temp_c"] as Double?).finiteOrNil
                )
                swimsByDate[ld, default: []].append(marker)
            }

            return nightRows.map { r in
                let bd: String = r["bio_date"]
                return ActogramDayRow(
                    bioDate: bd,
                    hasMainSleep: (r["has_main_sleep"] as Int? ?? 0) != 0,
                    tzOffsetMin: r["tz_offset_min"] as Int? ?? -480,
                    sleepOnsetLocalHr: (r["sleep_onset_local_hr"] as Double?).finiteOrNil,
                    sleepOffsetLocalHr: (r["sleep_offset_local_hr"] as Double?).finiteOrNil,
                    pdlmoHr: (r["pdlmo_hr"] as Double?).finiteOrNil,
                    lateC3C5RemMin: (r["late_c3_c5_rem_min"] as Double?).finiteOrNil,
                    deepMin: (r["deep_min"] as Double?).finiteOrNil,
                    isTravelAway: (r["is_travel_away"] as Int? ?? 0) != 0,
                    isPostReturnWindow: (r["is_post_return_window"] as Int? ?? 0) != 0,
                    tripDestination: r["trip_destination"],
                    sleepBlocks: blocksByDate[bd] ?? [],
                    morningBaySwims: swimsByDate[bd] ?? []
                )
            }
        }
    }

    // MARK: - Idempotent Upserts (Live HealthKit + MCP Deltas)

    public func upsertIntradayHR(_ samples: [IntradayHRSample]) async throws {
        guard !samples.isEmpty else { return }
        try await dbManager.write { db in
            for s in samples {
                guard s.hrBpm.isFinite else { continue }
                try db.execute(
                    sql: """
                    INSERT INTO intraday_hr (ts_utc, hr_bpm, context, bio_date, workout_id, tz_offset_min, source_name)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(ts_utc) DO UPDATE SET
                      hr_bpm = excluded.hr_bpm,
                      context = excluded.context,
                      bio_date = COALESCE(excluded.bio_date, intraday_hr.bio_date),
                      workout_id = COALESCE(excluded.workout_id, intraday_hr.workout_id),
                      tz_offset_min = excluded.tz_offset_min,
                      source_name = excluded.source_name
                    """,
                    arguments: [
                        s.tsUtcEpoch,
                        s.hrBpm,
                        s.context.rawValue,
                        s.bioDate,
                        s.workoutId,
                        s.tzOffsetMin,
                        s.sourceName,
                    ]
                )
            }
        }
    }

    public func upsertSleepStageBlocks(_ blocks: [SleepStageBlockRecord]) async throws {
        guard !blocks.isEmpty else { return }
        try await dbManager.write { db in
            for b in blocks {
                guard b.durationMin.isFinite else { continue }
                try db.execute(
                    sql: """
                    INSERT INTO sleep_stage_blocks
                      (block_id, bio_date, stage, is_staged_block, is_in_main_segment, start_utc, end_utc, tz_offset_min, duration_min, source_name)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(start_utc, end_utc, stage) DO UPDATE SET
                      bio_date = excluded.bio_date,
                      is_staged_block = excluded.is_staged_block,
                      is_in_main_segment = excluded.is_in_main_segment,
                      tz_offset_min = excluded.tz_offset_min,
                      duration_min = excluded.duration_min,
                      source_name = excluded.source_name
                    """,
                    arguments: [
                        b.blockId,
                        b.bioDate,
                        b.stage.rawValue,
                        b.isStagedBlock ? 1 : 0,
                        b.isInMainSegment ? 1 : 0,
                        b.startUtcEpoch,
                        b.endUtcEpoch,
                        b.tzOffsetMin,
                        b.durationMin,
                        b.sourceName,
                    ]
                )
            }
        }
    }

    public func upsertIntradayHRV(_ samples: [IntradayHRVSample]) async throws {
        guard !samples.isEmpty else { return }
        try await dbManager.write { db in
            for s in samples {
                guard s.hrvMs.isFinite else { continue }
                try db.execute(
                    sql: """
                    INSERT INTO intraday_hrv (ts_utc, tz_offset_min, coros_wake_date, hrv_ms, status, confidence, source)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(ts_utc) DO UPDATE SET
                      tz_offset_min = excluded.tz_offset_min,
                      coros_wake_date = COALESCE(excluded.coros_wake_date, intraday_hrv.coros_wake_date),
                      hrv_ms = excluded.hrv_ms,
                      status = COALESCE(excluded.status, intraday_hrv.status),
                      confidence = COALESCE(excluded.confidence, intraday_hrv.confidence),
                      source = excluded.source
                    """,
                    arguments: [
                        s.tsUtcEpoch,
                        s.tzOffsetMin,
                        s.corosWakeDate,
                        s.hrvMs,
                        s.status,
                        s.confidence.finiteOrNil,
                        s.source,
                    ]
                )
            }
        }
    }

    public func upsertIntradayStress(_ samples: [IntradayStressSample]) async throws {
        guard !samples.isEmpty else { return }
        try await dbManager.write { db in
            for s in samples {
                guard s.stress.isFinite else { continue }
                try db.execute(
                    sql: """
                    INSERT INTO intraday_stress (ts_utc, tz_offset_min, stress, score, stress_hrv, stress_hr, source)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(ts_utc) DO UPDATE SET
                      tz_offset_min = excluded.tz_offset_min,
                      stress = excluded.stress,
                      score = COALESCE(excluded.score, intraday_stress.score),
                      stress_hrv = COALESCE(excluded.stress_hrv, intraday_stress.stress_hrv),
                      stress_hr = COALESCE(excluded.stress_hr, intraday_stress.stress_hr),
                      source = excluded.source
                    """,
                    arguments: [
                        s.tsUtcEpoch,
                        s.tzOffsetMin,
                        s.stress,
                        s.score,
                        s.stressHrv.finiteOrNil,
                        s.stressHr.finiteOrNil,
                        s.source,
                    ]
                )
            }
        }
    }

    public func upsertSleepSegments(_ segments: [SleepSegmentRecord]) async throws {
        guard !segments.isEmpty else { return }
        try await dbManager.write { db in
            for s in segments {
                guard s.durationPeriodMin.isFinite else { continue }
                try db.execute(
                    sql: """
                    INSERT INTO sleep_segments
                      (segment_id, bio_date, coros_wake_date, segment_type, segment_index, start_utc, end_utc, tz_offset_min, duration_period_min, duration_asleep_min, year_repaired, source)
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(segment_id) DO UPDATE SET
                      bio_date = excluded.bio_date,
                      coros_wake_date = excluded.coros_wake_date,
                      segment_type = excluded.segment_type,
                      segment_index = excluded.segment_index,
                      start_utc = excluded.start_utc,
                      end_utc = excluded.end_utc,
                      tz_offset_min = excluded.tz_offset_min,
                      duration_period_min = excluded.duration_period_min,
                      duration_asleep_min = COALESCE(excluded.duration_asleep_min, sleep_segments.duration_asleep_min),
                      year_repaired = excluded.year_repaired,
                      source = excluded.source
                    """,
                    arguments: [
                        s.segmentId,
                        s.bioDate,
                        s.corosWakeDate,
                        s.segmentType,
                        s.segmentIndex,
                        s.startUtcEpoch,
                        s.endUtcEpoch,
                        s.tzOffsetMin,
                        s.durationPeriodMin,
                        s.durationAsleepMin.finiteOrNil,
                        s.yearRepaired ? 1 : 0,
                        s.source,
                    ]
                )
            }
        }
    }

    public func upsertSleepDailySummary(_ summaries: [SleepDailySummaryRecord]) async throws {
        guard !summaries.isEmpty else { return }
        try await dbManager.write { db in
            for s in summaries {
                try db.execute(
                    sql: """
                    INSERT INTO sleep_daily_summary (
                      bio_date, coros_wake_date, sleep_score, daily_sleep_min,
                      main_sleep_asleep_min, main_sleep_period_min, nap_total_min,
                      deep_pct, light_pct, rem_pct, awake_pct, awake_min, awake_count,
                      deep_min_reported, light_min_reported, rem_min_reported,
                      hrv_avg_reported_ms, hrv_evaluation, hrv_range_lo_ms, hrv_range_hi_ms, hrv_baseline_ms,
                      sleep_hr_avg_bpm, sleep_hr_min_bpm, sleep_hr_max_bpm,
                      is_split_main_sleep, main_segment_count, nap_segment_count, source
                    ) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      coros_wake_date = excluded.coros_wake_date,
                      sleep_score = COALESCE(excluded.sleep_score, sleep_daily_summary.sleep_score),
                      daily_sleep_min = COALESCE(excluded.daily_sleep_min, sleep_daily_summary.daily_sleep_min),
                      main_sleep_asleep_min = COALESCE(excluded.main_sleep_asleep_min, sleep_daily_summary.main_sleep_asleep_min),
                      main_sleep_period_min = COALESCE(excluded.main_sleep_period_min, sleep_daily_summary.main_sleep_period_min),
                      nap_total_min = COALESCE(excluded.nap_total_min, sleep_daily_summary.nap_total_min),
                      deep_pct = COALESCE(excluded.deep_pct, sleep_daily_summary.deep_pct),
                      light_pct = COALESCE(excluded.light_pct, sleep_daily_summary.light_pct),
                      rem_pct = COALESCE(excluded.rem_pct, sleep_daily_summary.rem_pct),
                      awake_pct = COALESCE(excluded.awake_pct, sleep_daily_summary.awake_pct),
                      awake_min = COALESCE(excluded.awake_min, sleep_daily_summary.awake_min),
                      awake_count = COALESCE(excluded.awake_count, sleep_daily_summary.awake_count),
                      deep_min_reported = COALESCE(excluded.deep_min_reported, sleep_daily_summary.deep_min_reported),
                      light_min_reported = COALESCE(excluded.light_min_reported, sleep_daily_summary.light_min_reported),
                      rem_min_reported = COALESCE(excluded.rem_min_reported, sleep_daily_summary.rem_min_reported),
                      hrv_avg_reported_ms = COALESCE(excluded.hrv_avg_reported_ms, sleep_daily_summary.hrv_avg_reported_ms),
                      hrv_evaluation = COALESCE(excluded.hrv_evaluation, sleep_daily_summary.hrv_evaluation),
                      hrv_range_lo_ms = COALESCE(excluded.hrv_range_lo_ms, sleep_daily_summary.hrv_range_lo_ms),
                      hrv_range_hi_ms = COALESCE(excluded.hrv_range_hi_ms, sleep_daily_summary.hrv_range_hi_ms),
                      hrv_baseline_ms = COALESCE(excluded.hrv_baseline_ms, sleep_daily_summary.hrv_baseline_ms),
                      sleep_hr_avg_bpm = COALESCE(excluded.sleep_hr_avg_bpm, sleep_daily_summary.sleep_hr_avg_bpm),
                      sleep_hr_min_bpm = COALESCE(excluded.sleep_hr_min_bpm, sleep_daily_summary.sleep_hr_min_bpm),
                      sleep_hr_max_bpm = COALESCE(excluded.sleep_hr_max_bpm, sleep_daily_summary.sleep_hr_max_bpm),
                      is_split_main_sleep = excluded.is_split_main_sleep,
                      main_segment_count = MAX(excluded.main_segment_count, COALESCE(sleep_daily_summary.main_segment_count, 0)),
                      nap_segment_count = MAX(excluded.nap_segment_count, COALESCE(sleep_daily_summary.nap_segment_count, 0)),
                      source = excluded.source
                    """,
                    arguments: [
                        s.bioDate, s.corosWakeDate, s.sleepScore, s.dailySleepMin,
                        s.mainSleepAsleepMin, s.mainSleepPeriodMin, s.napTotalMin,
                        s.deepPct, s.lightPct, s.remPct, s.awakePct, s.awakeMin, s.awakeCount,
                        s.deepMinReported, s.lightMinReported, s.remMinReported,
                        s.hrvAvgReportedMs, s.hrvEvaluation, s.hrvRangeLoMs, s.hrvRangeHiMs, s.hrvBaselineMs,
                        s.sleepHrAvgBpm, s.sleepHrMinBpm, s.sleepHrMaxBpm,
                        s.isSplitMainSleep ? 1 : 0, s.mainSegmentCount, s.napSegmentCount, s.source,
                    ]
                )
            }
        }
    }

    public func upsertDailyHealth(_ records: [DailyHealthRecord]) async throws {
        guard !records.isEmpty else { return }
        try await dbManager.write { db in
            for r in records {
                try db.execute(
                    sql: """
                    INSERT INTO daily_health (
                      calendar_date, steps, calories_kcal, exercise_min, avg_stress,
                      avg_hr_bpm, min_hr_bpm, max_hr_bpm, resting_hr_bpm,
                      sleep_hr_avg_bpm, sleep_hr_min_bpm, sleep_hr_max_bpm, source
                    ) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)
                    ON CONFLICT(calendar_date) DO UPDATE SET
                      steps = COALESCE(excluded.steps, daily_health.steps),
                      calories_kcal = COALESCE(excluded.calories_kcal, daily_health.calories_kcal),
                      exercise_min = COALESCE(excluded.exercise_min, daily_health.exercise_min),
                      avg_stress = COALESCE(excluded.avg_stress, daily_health.avg_stress),
                      avg_hr_bpm = COALESCE(excluded.avg_hr_bpm, daily_health.avg_hr_bpm),
                      min_hr_bpm = COALESCE(excluded.min_hr_bpm, daily_health.min_hr_bpm),
                      max_hr_bpm = COALESCE(excluded.max_hr_bpm, daily_health.max_hr_bpm),
                      resting_hr_bpm = COALESCE(excluded.resting_hr_bpm, daily_health.resting_hr_bpm),
                      sleep_hr_avg_bpm = COALESCE(excluded.sleep_hr_avg_bpm, daily_health.sleep_hr_avg_bpm),
                      sleep_hr_min_bpm = COALESCE(excluded.sleep_hr_min_bpm, daily_health.sleep_hr_min_bpm),
                      sleep_hr_max_bpm = COALESCE(excluded.sleep_hr_max_bpm, daily_health.sleep_hr_max_bpm),
                      source = excluded.source
                    """,
                    arguments: [
                        r.calendarDate, r.steps, r.caloriesKcal, r.exerciseMin, r.avgStress,
                        r.avgHrBpm, r.minHrBpm, r.maxHrBpm, r.restingHrBpm,
                        r.sleepHrAvgBpm, r.sleepHrMinBpm, r.sleepHrMaxBpm, r.source,
                    ]
                )
            }
        }
    }

    /// Merges `queryDailyHealthData` sleep HR & stage enrichments into `sleep_daily_summary`
    /// so `sleep_hr_min_bpm` is available as an explicit fallback for `FLOOR BPM`.
    public func applySleepDailyEnrichments(_ enrichments: [String: SleepDailyEnrichment]) async throws {
        guard !enrichments.isEmpty else { return }
        try await dbManager.write { db in
            for (bioDate, e) in enrichments {
                try db.execute(
                    sql: """
                    INSERT INTO sleep_daily_summary (
                      bio_date, coros_wake_date,
                      deep_min_reported, light_min_reported, rem_min_reported,
                      sleep_hr_avg_bpm, sleep_hr_min_bpm, sleep_hr_max_bpm,
                      is_split_main_sleep, main_segment_count, nap_segment_count, source
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0, 0, 0, 'mcp_daily_health')
                    ON CONFLICT(bio_date) DO UPDATE SET
                      deep_min_reported = COALESCE(excluded.deep_min_reported, sleep_daily_summary.deep_min_reported),
                      light_min_reported = COALESCE(excluded.light_min_reported, sleep_daily_summary.light_min_reported),
                      rem_min_reported = COALESCE(excluded.rem_min_reported, sleep_daily_summary.rem_min_reported),
                      sleep_hr_avg_bpm = COALESCE(excluded.sleep_hr_avg_bpm, sleep_daily_summary.sleep_hr_avg_bpm),
                      sleep_hr_min_bpm = COALESCE(excluded.sleep_hr_min_bpm, sleep_daily_summary.sleep_hr_min_bpm),
                      sleep_hr_max_bpm = COALESCE(excluded.sleep_hr_max_bpm, sleep_daily_summary.sleep_hr_max_bpm)
                    """,
                    arguments: [
                        bioDate,
                        bioDate,
                        e.deepMinReported.finiteOrNil,
                        e.lightMinReported.finiteOrNil,
                        e.remMinReported.finiteOrNil,
                        e.sleepHrAvgBpm.finiteOrNil,
                        e.sleepHrMinBpm.finiteOrNil,
                        e.sleepHrMaxBpm.finiteOrNil,
                    ]
                )
            }
        }
    }

    /// Returns recent bio_dates (after `sinceBioDate`) that have recorded main sleep but lack 3-min overnight HR samples.
    public func fetchRecentNightsMissingOvernightHR(sinceBioDate: String) async throws -> [String] {
        try await dbManager.read { db in
            try String.fetchAll(
                db,
                sql: """
                SELECT nf.bio_date
                FROM gold_night_features nf
                LEFT JOIN gold_hr_nadir_kinetics hn ON hn.bio_date = nf.bio_date
                WHERE nf.bio_date > ?
                  AND nf.has_main_sleep = 1
                  AND COALESCE(hn.has_overnight_hr, 0) = 0
                ORDER BY nf.bio_date ASC
                """,
                arguments: [sinceBioDate]
            )
        }
    }

    /// Detects post-seed nights where raw `intraday_hr` samples exist inside the sleep window
    /// yet Gold metrics (`nn_hr_bpm`, `lemurs_nadir_bin_pct`, or `hr_hrv_antiphase_r`) are still NULL.
    public func fetchPostSeedNightsNeedingHrSelfHeal(sinceBioDate: String? = nil) async throws -> [String] {
        let cutoff = sinceBioDate ?? PersonalProfileStore.current.seedCutoffBioDate
        return try await dbManager.read { db in
            try String.fetchAll(
                db,
                sql: """
                SELECT nf.bio_date
                FROM gold_night_features nf
                LEFT JOIN gold_hr_nadir_kinetics hn ON hn.bio_date = nf.bio_date
                LEFT JOIN gold_v8_sri_prewake sp ON sp.bio_date = nf.bio_date
                LEFT JOIN gold_ultradian_waves uw ON uw.bio_date = nf.bio_date
                WHERE nf.bio_date > ?
                  AND nf.has_main_sleep = 1
                  AND nf.main_start_utc IS NOT NULL
                  AND nf.main_end_utc IS NOT NULL
                  AND (hn.nn_hr_bpm IS NULL OR sp.lemurs_nadir_bin_pct IS NULL OR uw.hr_hrv_antiphase_r IS NULL)
                  AND EXISTS (
                    SELECT 1 FROM intraday_hr h
                    WHERE h.ts_utc >= nf.main_start_utc
                      AND h.ts_utc <= nf.main_end_utc
                      AND h.context != 'workout'
                    LIMIT 1
                  )
                ORDER BY nf.bio_date ASC
                """,
                arguments: [cutoff]
            )
        }
    }

    public func upsertTrainingLoad(_ records: [TrainingLoadDailyRecord]) async throws {
        guard !records.isEmpty else { return }
        try await dbManager.write { db in
            for r in records {
                try db.execute(
                    sql: """
                    INSERT INTO training_load_daily (
                      calendar_date, comment, short_term_load, long_term_load, load_ratio,
                      recovery_pct, recovery_level, est_full_recovery_hr, source
                    ) VALUES (?,?,?,?,?,?,?,?,?)
                    ON CONFLICT(calendar_date) DO UPDATE SET
                      comment = COALESCE(excluded.comment, training_load_daily.comment),
                      short_term_load = COALESCE(excluded.short_term_load, training_load_daily.short_term_load),
                      long_term_load = COALESCE(excluded.long_term_load, training_load_daily.long_term_load),
                      load_ratio = COALESCE(excluded.load_ratio, training_load_daily.load_ratio),
                      recovery_pct = COALESCE(excluded.recovery_pct, training_load_daily.recovery_pct),
                      recovery_level = COALESCE(excluded.recovery_level, training_load_daily.recovery_level),
                      est_full_recovery_hr = COALESCE(excluded.est_full_recovery_hr, training_load_daily.est_full_recovery_hr),
                      source = excluded.source
                    """,
                    arguments: [
                        r.calendarDate, r.comment, r.shortTermLoad, r.longTermLoad, r.loadRatio,
                        r.recoveryPct, r.recoveryLevel, r.estFullRecoveryHr, r.source,
                    ]
                )
            }
        }
    }

    public func upsertWorkoutWithTelemetry(
        workout: WorkoutUpsertRecord,
        telemetry: Telemetry1HzSeries?,
        gpsPolyline: Polyline5.SimplifiedPolyline?
    ) async throws {
        let encodedBlob = try telemetry.map { try Telemetry1HzCodec.encode($0) }
        try await dbManager.write { db in
            try db.execute(
                sql: """
                INSERT INTO workouts (
                  workout_id, fit_path, sport, sub_sport, modality, location_name, sport_type_code,
                  start_utc, end_utc, tz_name, tz_offset_min, local_date, target_sleep_bio_date,
                  local_start_hr, local_end_hr, duration_sec, elapsed_sec, distance_m, calories_kcal,
                  total_ascent_m, total_descent_m, avg_hr_bpm, max_hr_bpm, min_hr_bpm,
                  hr_max_calib_bpm, hr_rest_calib_bpm, z1_z2_sec, z3_sec, z4_z5_sec, trimp_exp,
                  avg_speed_mps, avg_effort_pace_mps, avg_power_w, avg_cadence,
                  avg_stance_time_ms, avg_vertical_osc_mm, avg_vertical_ratio_pct, avg_step_length_mm,
                  is_outdoor, start_lat, start_lon, avg_temp_c, min_record_temp_c,
                  record_count, parse_warnings
                ) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
                ON CONFLICT(workout_id) DO UPDATE SET
                  sport = excluded.sport,
                  sub_sport = excluded.sub_sport,
                  modality = excluded.modality,
                  location_name = COALESCE(excluded.location_name, workouts.location_name),
                  sport_type_code = COALESCE(excluded.sport_type_code, workouts.sport_type_code),
                  start_utc = excluded.start_utc,
                  end_utc = excluded.end_utc,
                  tz_name = COALESCE(excluded.tz_name, workouts.tz_name),
                  tz_offset_min = excluded.tz_offset_min,
                  local_date = excluded.local_date,
                  target_sleep_bio_date = COALESCE(excluded.target_sleep_bio_date, workouts.target_sleep_bio_date),
                  local_start_hr = COALESCE(excluded.local_start_hr, workouts.local_start_hr),
                  local_end_hr = COALESCE(excluded.local_end_hr, workouts.local_end_hr),
                  duration_sec = excluded.duration_sec,
                  elapsed_sec = COALESCE(excluded.elapsed_sec, workouts.elapsed_sec),
                  distance_m = COALESCE(excluded.distance_m, workouts.distance_m),
                  calories_kcal = COALESCE(excluded.calories_kcal, workouts.calories_kcal),
                  total_ascent_m = COALESCE(excluded.total_ascent_m, workouts.total_ascent_m),
                  total_descent_m = COALESCE(excluded.total_descent_m, workouts.total_descent_m),
                  avg_hr_bpm = COALESCE(excluded.avg_hr_bpm, workouts.avg_hr_bpm),
                  max_hr_bpm = COALESCE(excluded.max_hr_bpm, workouts.max_hr_bpm),
                  min_hr_bpm = COALESCE(excluded.min_hr_bpm, workouts.min_hr_bpm),
                  trimp_exp = COALESCE(excluded.trimp_exp, workouts.trimp_exp),
                  avg_speed_mps = COALESCE(excluded.avg_speed_mps, workouts.avg_speed_mps),
                  avg_effort_pace_mps = COALESCE(excluded.avg_effort_pace_mps, workouts.avg_effort_pace_mps),
                  avg_power_w = COALESCE(excluded.avg_power_w, workouts.avg_power_w),
                  avg_cadence = COALESCE(excluded.avg_cadence, workouts.avg_cadence),
                  avg_stance_time_ms = COALESCE(excluded.avg_stance_time_ms, workouts.avg_stance_time_ms),
                  avg_vertical_osc_mm = COALESCE(excluded.avg_vertical_osc_mm, workouts.avg_vertical_osc_mm),
                  avg_vertical_ratio_pct = COALESCE(excluded.avg_vertical_ratio_pct, workouts.avg_vertical_ratio_pct),
                  avg_step_length_mm = COALESCE(excluded.avg_step_length_mm, workouts.avg_step_length_mm),
                  is_outdoor = excluded.is_outdoor,
                  start_lat = COALESCE(excluded.start_lat, workouts.start_lat),
                  start_lon = COALESCE(excluded.start_lon, workouts.start_lon),
                  avg_temp_c = COALESCE(excluded.avg_temp_c, workouts.avg_temp_c),
                  min_record_temp_c = COALESCE(excluded.min_record_temp_c, workouts.min_record_temp_c),
                  record_count = excluded.record_count,
                  parse_warnings = excluded.parse_warnings
                """,
                arguments: [
                    workout.workoutId, workout.fitPath, workout.sport, workout.subSport, workout.modality,
                    workout.locationName, workout.sportTypeCode, workout.startUtcEpoch, workout.endUtcEpoch,
                    workout.tzName, workout.tzOffsetMin, workout.localDate, workout.targetSleepBioDate,
                    workout.localStartHr, workout.localEndHr, workout.durationSec, workout.elapsedSec,
                    workout.distanceM, workout.caloriesKcal, workout.totalAscentM, workout.totalDescentM,
                    workout.avgHrBpm, workout.maxHrBpm, workout.minHrBpm,
                    workout.hrMaxCalibBpm, workout.hrRestCalibBpm, workout.z1Z2Sec, workout.z3Sec, workout.z4Z5Sec,
                    workout.trimpExp, workout.avgSpeedMps, workout.avgEffortPaceMps, workout.avgPowerW,
                    workout.avgCadence, workout.avgStanceTimeMs, workout.avgVerticalOscMm,
                    workout.avgVerticalRatioPct, workout.avgStepLengthMm, workout.isOutdoor ? 1 : 0,
                    workout.startLat, workout.startLon, workout.avgTempC, workout.minRecordTempC,
                    workout.recordCount, workout.parseWarnings,
                ]
            )

            if let encoded = encodedBlob {
                try db.execute(
                    sql: """
                    INSERT INTO workout_telemetry_1hz (workout_id, sample_count, raw_byte_length, codec, blob)
                    VALUES (?, ?, ?, ?, ?)
                    ON CONFLICT(workout_id) DO UPDATE SET
                      sample_count = excluded.sample_count,
                      raw_byte_length = excluded.raw_byte_length,
                      codec = excluded.codec,
                      blob = excluded.blob
                    """,
                    arguments: [workout.workoutId, encoded.sampleCount, encoded.rawByteLength, encoded.codec, encoded.blob]
                )
            }

            if let gps = gpsPolyline {
                try db.execute(
                    sql: """
                    INSERT INTO workout_gps_polylines (
                      workout_id, point_count_raw, point_count_reduced, polyline5,
                      bbox_min_lat, bbox_max_lat, bbox_min_lon, bbox_max_lon
                    ) VALUES (?,?,?,?,?,?,?,?)
                    ON CONFLICT(workout_id) DO UPDATE SET
                      point_count_raw = excluded.point_count_raw,
                      point_count_reduced = excluded.point_count_reduced,
                      polyline5 = excluded.polyline5,
                      bbox_min_lat = excluded.bbox_min_lat,
                      bbox_max_lat = excluded.bbox_max_lat,
                      bbox_min_lon = excluded.bbox_min_lon,
                      bbox_max_lon = excluded.bbox_max_lon
                    """,
                    arguments: [
                        workout.workoutId, gps.rawCount, gps.reducedCount, gps.polyline5,
                        gps.bbox.minLat, gps.bbox.maxLat, gps.bbox.minLon, gps.bbox.maxLon,
                    ]
                )
            }
        }

        // Idempotent on-device continual learning step for newly ingested running/swimming/cycling workouts.
        try? await ExpertsOrchestrator.applyWorkoutOnlineUpdateIfNew(repository: self, workoutId: workout.workoutId)
    }

    // MARK: - Row Mappers

    private static func mapDailyNightRow(_ r: Row) -> DailyNightRow {
        DailyNightRow(
            bioDate: r["bio_date"],
            hasMainSleep: (r["has_main_sleep"] as Int? ?? 0) != 0,
            isSplitMainSleep: (r["is_split_main_sleep"] as Int? ?? 0) != 0,
            mainSegmentCount: r["main_segment_count"] as Int? ?? 0,
            napSegmentCount: r["nap_segment_count"] as Int? ?? 0,
            mainStartUtc: r["main_start_utc"],
            mainEndUtc: r["main_end_utc"],
            tzOffsetMin: r["tz_offset_min"],
            sleepOnsetLocalHr: (r["sleep_onset_local_hr"] as Double?).finiteOrNil,
            sleepOffsetLocalHr: (r["sleep_offset_local_hr"] as Double?).finiteOrNil,
            sleepMidpointLocalHr: (r["sleep_midpoint_local_hr"] as Double?).finiteOrNil,
            mainSleepAsleepMin: (r["main_sleep_asleep_min"] as Double?).finiteOrNil,
            mainSleepPeriodMin: (r["main_sleep_period_min"] as Double?).finiteOrNil,
            napTotalMin: (r["nap_total_min"] as Double?).finiteOrNil,
            sleepEfficiencyPct: (r["sleep_efficiency_pct"] as Double?).finiteOrNil,
            sleepDebt1dMin: (r["sleep_debt_1d_min"] as Double?).finiteOrNil,
            sleepDebt3dMin: (r["sleep_debt_3d_min"] as Double?).finiteOrNil,
            sleepScore: (r["sleep_score"] as Double?).finiteOrNil,
            deepPct: (r["deep_pct"] as Double?).finiteOrNil,
            lightPct: (r["light_pct"] as Double?).finiteOrNil,
            remPct: (r["rem_pct"] as Double?).finiteOrNil,
            awakePct: (r["awake_pct"] as Double?).finiteOrNil,
            awakeMin: (r["awake_min"] as Double?).finiteOrNil,
            preSleepStress3hMean: (r["pre_sleep_stress_3h_mean"] as Double?).finiteOrNil,
            onsetStress60mMean: (r["onset_stress_60m_mean"] as Double?).finiteOrNil,
            inSleepStressMean: (r["in_sleep_stress_mean"] as Double?).finiteOrNil,
            inSleepHrvMean: (r["in_sleep_hrv_mean"] as Double?).finiteOrNil,
            hrvZscore28d: (r["hrv_zscore_28d"] as Double?).finiteOrNil,
            wearCoveragePct: (r["wear_coverage_pct"] as Double?).finiteOrNil,
            deepMin: (r["deep_min"] as Double?).finiteOrNil,
            lightMin: (r["light_min"] as Double?).finiteOrNil,
            remMin: (r["rem_min"] as Double?).finiteOrNil,
            awakeBlockMin: (r["awake_block_min"] as Double?).finiteOrNil,
            hasOvernightHr: (r["has_overnight_hr"] as Int? ?? 0) != 0,
            hrMeanBpm: (r["hr_mean_bpm"] as Double?).finiteOrNil,
            rawMinHrBpm: (r["raw_min_hr_bpm"] as Double?).finiteOrNil,
            nnHrBpm: (r["nn_hr_bpm"] as Double?).finiteOrNil,
            nnHrZscore28d: (r["nn_hr_zscore_28d"] as Double?).finiteOrNil,
            timeToNadirMin: (r["time_to_nadir_min"] as Double?).finiteOrNil,
            timeToNadirPct: (r["time_to_nadir_pct"] as Double?).finiteOrNil,
            hrDipSlopeFirst3h: (r["hr_dip_slope_first_3h"] as Double?).finiteOrNil,
            hammockIndex: (r["hammock_index"] as Double?).finiteOrNil,
            hrHrvAntiphaseR: (r["hr_hrv_antiphase_r"] as Double?).finiteOrNil,
            ultradianHrvPeriodMin: (r["ultradian_hrv_period_min"] as Double?).finiteOrNil,
            ultradianHrvPower: (r["ultradian_hrv_power"] as Double?).finiteOrNil,
            hrvDeepMeanMs: (r["hrv_deep_mean_ms"] as Double?).finiteOrNil,
            hrvRemMeanMs: (r["hrv_rem_mean_ms"] as Double?).finiteOrNil,
            hrDeepMeanBpm: (r["hr_deep_mean_bpm"] as Double?).finiteOrNil,
            hrRemMeanBpm: (r["hr_rem_mean_bpm"] as Double?).finiteOrNil,
            nCompleteCycles: r["n_complete_cycles"],
            earlyC1C2DeepMin: (r["early_c1_c2_deep_min"] as Double?).finiteOrNil,
            lateC3C5RemMin: (r["late_c3_c5_rem_min"] as Double?).finiteOrNil,
            hasNap: (r["has_nap"] as Int? ?? 0) != 0,
            napCount: r["nap_count"],
            napStagedMin: (r["nap_staged_min"] as Double?).finiteOrNil,
            napUnspecifiedMin: (r["nap_unspecified_min"] as Double?).finiteOrNil,
            napHrMean: (r["nap_hr_mean"] as Double?).finiteOrNil,
            napHrvMean: (r["nap_hrv_mean"] as Double?).finiteOrNil,
            markovEntropyRate: (r["markov_entropy_rate"] as Double?).finiteOrNil,
            transitionsN: r["transitions_n"],
            isTravelAway: (r["is_travel_away"] as Int? ?? 0) != 0,
            isPostReturnWindow: (r["is_post_return_window"] as Int? ?? 0) != 0,
            daysSinceReturn: r["days_since_return"],
            tripId: r["trip_id"],
            tripDestination: r["trip_destination"],
            tripDirection: r["trip_direction"],
            tzDeltaFromSfHr: (r["tz_delta_from_sf_hr"] as Double?).finiteOrNil,
            regimeId: r["regime_id"],
            regimeLabel: r["regime_label"],
            isStrainTrough: (r["is_strain_trough"] as Int? ?? 0) != 0,
            troughEpisodeId: r["trough_episode_id"],
            isGapPropagated: (r["is_gap_propagated"] as Int? ?? 0) != 0,
            cbtMinHr: (r["cbt_min_hr"] as Double?).finiteOrNil,
            pdlmoHr: (r["pdlmo_hr"] as Double?).finiteOrNil,
            oscillatorAmplitude: (r["oscillator_amplitude"] as Double?).finiteOrNil,
            pdlmoShift1dMin: (r["pdlmo_shift_1d_min"] as Double?).finiteOrNil,
            phaseAngleOnsetHr: (r["phase_angle_onset_hr"] as Double?).finiteOrNil,
            phaseAngleMidpointHr: (r["phase_angle_midpoint_hr"] as Double?).finiteOrNil,
            sri7dMain: (r["sri_7d_main"] as Double?).finiteOrNil,
            sri14dMain: (r["sri_14d_main"] as Double?).finiteOrNil,
            prewakeHrSlope60m: (r["prewake_hr_slope_60m"] as Double?).finiteOrNil,
            lemursNadirBinPct: (r["lemurs_nadir_bin_pct"] as Double?).finiteOrNil,
            lastStageBeforeWake: r["last_stage_before_wake"],
            isBelow50bpmNadir: (r["is_below_50bpm_nadir"] as Int? ?? 0) != 0,
            lnRmssdCv7d: (r["ln_rmssd_cv_7d"] as Double?).finiteOrNil,
            rmssdCvQuadrant: r["rmssd_cv_quadrant"],
            sportPrimaryLag0: r["sport_primary_lag0"],
            runTrimpLag0: (r["run_trimp_lag0"] as Double?).finiteOrNil,
            trackTrimpLag0: (r["track_trimp_lag0"] as Double?).finiteOrNil,
            swimTrimpLag0: (r["swim_trimp_lag0"] as Double?).finiteOrNil,
            cycleTrimpLag0: (r["cycle_trimp_lag0"] as Double?).finiteOrNil,
            lag0TrimpClean: (r["lag0_trimp_clean"] as Double?).finiteOrNil,
            lag0TrimmedActiveHr: (r["lag0_trimmed_active_hr"] as Double?).finiteOrNil,
            predNnHrRidgeExp: (r["pred_nn_hr_ridge_exp"] as Double?).finiteOrNil,
            predNnHrRidgeOnsetExp: (r["pred_nn_hr_ridge_onset_exp"] as Double?).finiteOrNil,
            dailyTrimp: (r["daily_trimp"] as Double?).finiteOrNil,
            banisterCtl42d: (r["banister_ctl_42d"] as Double?).finiteOrNil,
            banisterAtl7d: (r["banister_atl_7d"] as Double?).finiteOrNil,
            banisterTsbStd: (r["banister_tsb_std"] as Double?).finiteOrNil,
            hrvRmssdDiff7d: (r["hrv_rmssd_diff_7d"] as Double?).finiteOrNil,
            trimp3d: (r["trimp_3d"] as Double?).finiteOrNil,
            trimp7d: (r["trimp_7d"] as Double?).finiteOrNil,
            cycleTrimp3d: (r["cycle_trimp_3d"] as Double?).finiteOrNil,
            oofProbStrain3dLr2: (r["oof_prob_strain3d_lr2"] as Double?).finiteOrNil,
            oofProbOnset7dLrParsim: (r["oof_prob_onset7d_lr_parsim"] as Double?).finiteOrNil,
            bocpdCpProb: (r["bocpd_cp_prob"] as Double?).finiteOrNil,
            hmmOnlineStrainProb: (r["hmm_online_strain_prob"] as Double?).finiteOrNil,
            mistimingHr: (r["mistiming_hr"] as Double?).finiteOrNil,
            irregularityHr: (r["irregularity_hr"] as Double?).finiteOrNil,
            cpdHr: (r["cpd_hr"] as Double?).finiteOrNil,
            absMistimingHr: (r["abs_mistiming_hr"] as Double?).finiteOrNil,
            lag0WorkoutCount: r["lag0_workout_count"],
            lag0TrimpExp: (r["lag0_trimp_exp"] as Double?).finiteOrNil,
            lag0HasOpenWaterSwim: (r["lag0_has_open_water_swim"] as Int? ?? 0) != 0,
            lag0HasRoadCycling: (r["lag0_has_road_cycling"] as Int? ?? 0) != 0,
            lag0HasTrackRun: (r["lag0_has_track_run"] as Int? ?? 0) != 0,
            lag0LastWorkoutEndUtc: r["lag0_last_workout_end_utc"],
            hoursWorkoutEndToSleep: (r["hours_workout_end_to_sleep"] as Double?).finiteOrNil,
            nextWorkoutId: r["next_workout_id"],
            nextWorkoutModality: r["next_workout_modality"],
            nextAerobicDecouplingPct: (r["next_aerobic_decoupling_pct"] as Double?).finiteOrNil,
            nextStanceTimeDriftPct: (r["next_stance_time_drift_pct"] as Double?).finiteOrNil
        )
    }

    private static func mapWorkoutSummaryRow(_ r: Row) -> WorkoutSummaryRow {
        let bbox: GPSBoundingBox?
        if let minLat: Double = r["bbox_min_lat"],
           let maxLat: Double = r["bbox_max_lat"],
           let minLon: Double = r["bbox_min_lon"],
           let maxLon: Double = r["bbox_max_lon"],
           minLat.isFinite, maxLat.isFinite, minLon.isFinite, maxLon.isFinite {
            bbox = GPSBoundingBox(minLat: minLat, maxLat: maxLat, minLon: minLon, maxLon: maxLon)
        } else {
            bbox = nil
        }

        return WorkoutSummaryRow(
            workoutId: r["workout_id"],
            sport: r["sport"] as String? ?? "other",
            subSport: r["sub_sport"] as String? ?? "other",
            modality: r["modality"] as String? ?? "other",
            locationName: r["location_name"],
            sportTypeCode: r["sport_type_code"],
            startUtcEpoch: r["start_utc"] as Int64? ?? 0,
            endUtcEpoch: r["end_utc"] as Int64? ?? 0,
            tzOffsetMin: r["tz_offset_min"] as Int? ?? -480,
            localDate: r["local_date"] as String? ?? "",
            targetSleepBioDate: r["target_sleep_bio_date"],
            localStartHr: (r["local_start_hr"] as Double?).finiteOrNil,
            localEndHr: (r["local_end_hr"] as Double?).finiteOrNil,
            durationSec: (r["duration_sec"] as Double?).finiteOrNil ?? 0.0,
            elapsedSec: (r["elapsed_sec"] as Double?).finiteOrNil,
            distanceM: (r["distance_m"] as Double?).finiteOrNil,
            caloriesKcal: (r["calories_kcal"] as Double?).finiteOrNil,
            totalAscentM: (r["total_ascent_m"] as Double?).finiteOrNil,
            totalDescentM: (r["total_descent_m"] as Double?).finiteOrNil,
            avgHrBpm: (r["avg_hr_bpm"] as Double?).finiteOrNil,
            maxHrBpm: (r["max_hr_bpm"] as Double?).finiteOrNil,
            minHrBpm: (r["min_hr_bpm"] as Double?).finiteOrNil,
            z1Z2Sec: (r["z1_z2_sec"] as Double?).finiteOrNil,
            z3Sec: (r["z3_sec"] as Double?).finiteOrNil,
            z4Z5Sec: (r["z4_z5_sec"] as Double?).finiteOrNil,
            trimpExp: (r["trimp_exp"] as Double?).finiteOrNil,
            avgSpeedMps: (r["avg_speed_mps"] as Double?).finiteOrNil,
            avgEffortPaceMps: (r["avg_effort_pace_mps"] as Double?).finiteOrNil,
            avgPowerW: (r["avg_power_w"] as Double?).finiteOrNil,
            avgCadence: (r["avg_cadence"] as Double?).finiteOrNil,
            efficiencyFactor: (r["efficiency_factor"] as Double?).finiteOrNil,
            efficiencyMetric: r["efficiency_metric"],
            aerobicDecouplingPct: (r["aerobic_decoupling_pct"] as Double?).finiteOrNil,
            avgStanceTimeMs: (r["avg_stance_time_ms"] as Double?).finiteOrNil,
            stanceTimeDriftPct: (r["stance_time_drift_pct"] as Double?).finiteOrNil,
            avgVerticalOscMm: (r["avg_vertical_osc_mm"] as Double?).finiteOrNil,
            avgVerticalRatioPct: (r["avg_vertical_ratio_pct"] as Double?).finiteOrNil,
            avgStepLengthMm: (r["avg_step_length_mm"] as Double?).finiteOrNil,
            isOutdoor: (r["is_outdoor"] as Int? ?? 0) != 0,
            startLat: (r["start_lat"] as Double?).finiteOrNil,
            startLon: (r["start_lon"] as Double?).finiteOrNil,
            avgTempC: (r["avg_temp_c"] as Double?).finiteOrNil,
            minRecordTempC: (r["min_record_temp_c"] as Double?).finiteOrNil,
            solarElevationDeg: (r["solar_elevation_deg"] as Double?).finiteOrNil,
            outdoorDaylightMin: (r["outdoor_daylight_min"] as Double?).finiteOrNil,
            coldWaterDose: (r["cold_water_dose"] as Double?).finiteOrNil,
            recordCount: r["record_count"] as Int? ?? 0,
            parseWarnings: r["parse_warnings"] as Int? ?? 0,
            polyline5: r["polyline5"],
            gpsBbox: bbox,
            hrStartBpm: (r["hr_start_bpm"] as Double?).finiteOrNil,
            hrDeltaFirst180sBpm: (r["hr_delta_first_180s_bpm"] as Double?).finiteOrNil,
            tauOnSec: (r["tau_on_sec"] as Double?).finiteOrNil,
            hrr60CleanBpm: (r["hrr60_clean_bpm"] as Double?).finiteOrNil,
            runEffGapEf: (r["run_eff_gap_ef"] as Double?).finiteOrNil,
            swimEffTempAdj: (r["swim_eff_temp_adj"] as Double?).finiteOrNil,
            cycleEffElevAdj: (r["cycle_eff_elev_adj"] as Double?).finiteOrNil,
            sportEffZscore: (r["sport_eff_zscore"] as Double?).finiteOrNil,
            pctHrmax: (r["pct_hrmax"] as Double?).finiteOrNil,
            z1Z2Pct: (r["z1_z2_pct"] as Double?).finiteOrNil,
            z3Pct: (r["z3_pct"] as Double?).finiteOrNil,
            z4Z5Pct: (r["z4_z5_pct"] as Double?).finiteOrNil,
            intensityClass: r["intensity_class"],
            hasRunningBiomech: (r["has_running_biomech"] as Int? ?? 0) != 0,
            gctMeanMs: (r["gct_mean_ms"] as Double?).finiteOrNil,
            gctFirst25Ms: (r["gct_first25_ms"] as Double?).finiteOrNil,
            gctLast25Ms: (r["gct_last25_ms"] as Double?).finiteOrNil,
            gctDriftPct: (r["gct_drift_pct"] as Double?).finiteOrNil,
            dutyFactorMean: (r["duty_factor_mean"] as Double?).finiteOrNil,
            dutyFactorDriftPct: (r["duty_factor_drift_pct"] as Double?).finiteOrNil,
            kVertMorinMean: (r["k_vert_morin_mean"] as Double?).finiteOrNil,
            kVertMorinDriftPct: (r["k_vert_morin_drift_pct"] as Double?).finiteOrNil,
            kVertObsMean: (r["k_vert_obs_mean"] as Double?).finiteOrNil,
            kVertObsDriftPct: (r["k_vert_obs_drift_pct"] as Double?).finiteOrNil,
            cadenceSpmMean: (r["cadence_spm_mean"] as Double?).finiteOrNil,
            cadenceDriftPct: (r["cadence_drift_pct"] as Double?).finiteOrNil,
            swimDpsMPerCycle: (r["swim_dps_m_per_cycle"] as Double?).finiteOrNil,
            swimStrokeRateCpm: (r["swim_stroke_rate_cpm"] as Double?).finiteOrNil,
            swimWaterTempC: (r["swim_water_temp_c"] as Double?).finiteOrNil
        )
    }

    private static func mapSleepSegment(_ r: Row) -> SleepSegmentRecord {
        SleepSegmentRecord(
            segmentId: r["segment_id"],
            bioDate: r["bio_date"] as String? ?? "",
            corosWakeDate: r["coros_wake_date"] as String? ?? "",
            segmentType: r["segment_type"] as String? ?? "main",
            segmentIndex: r["segment_index"] as Int? ?? 1,
            startUtcEpoch: r["start_utc"] as Int64? ?? 0,
            endUtcEpoch: r["end_utc"] as Int64? ?? 0,
            tzOffsetMin: r["tz_offset_min"] as Int? ?? -480,
            durationPeriodMin: (r["duration_period_min"] as Double?).finiteOrNil ?? 0.0,
            durationAsleepMin: (r["duration_asleep_min"] as Double?).finiteOrNil,
            yearRepaired: (r["year_repaired"] as Int? ?? 0) != 0,
            source: r["source"] as String? ?? "seed"
        )
    }

    private static func mapSleepStageBlock(_ r: Row) -> SleepStageBlockRecord {
        let rawStage: String = r["stage"] as String? ?? "light"
        let stage = SleepStage(rawValue: rawStage) ?? .light
        return SleepStageBlockRecord(
            blockId: r["block_id"],
            bioDate: r["bio_date"] as String? ?? "",
            stage: stage,
            isStagedBlock: (r["is_staged_block"] as Int? ?? (stage.isStaged ? 1 : 0)) != 0,
            isInMainSegment: (r["is_in_main_segment"] as Int? ?? 1) != 0,
            startUtcEpoch: r["start_utc"] as Int64? ?? 0,
            endUtcEpoch: r["end_utc"] as Int64? ?? 0,
            tzOffsetMin: r["tz_offset_min"] as Int? ?? -480,
            durationMin: (r["duration_min"] as Double?).finiteOrNil ?? 0.0,
            sourceName: r["source_name"] as String? ?? "COROS"
        )
    }

    private static func mapIntradayHR(_ r: Row) -> IntradayHRSample {
        let rawCtx: String = r["context"] as String? ?? "other_worn"
        let ctx = HRContext(rawValue: rawCtx) ?? .otherWorn
        return IntradayHRSample(
            tsUtcEpoch: r["ts_utc"],
            hrBpm: (r["hr_bpm"] as Double?).finiteOrNil ?? 0.0,
            context: ctx,
            bioDate: r["bio_date"],
            workoutId: r["workout_id"],
            tzOffsetMin: r["tz_offset_min"] as Int? ?? -480,
            sourceName: r["source_name"] as String? ?? "COROS"
        )
    }

    private static func mapIntradayHRV(_ r: Row) -> IntradayHRVSample {
        IntradayHRVSample(
            tsUtcEpoch: r["ts_utc"],
            tzOffsetMin: r["tz_offset_min"] as Int? ?? -480,
            corosWakeDate: r["coros_wake_date"],
            hrvMs: (r["hrv_ms"] as Double?).finiteOrNil ?? 0.0,
            status: r["status"],
            confidence: (r["confidence"] as Double?).finiteOrNil,
            source: r["source"] as String? ?? "seed"
        )
    }

    private static func mapIntradayStress(_ r: Row) -> IntradayStressSample {
        IntradayStressSample(
            tsUtcEpoch: r["ts_utc"],
            tzOffsetMin: r["tz_offset_min"] as Int? ?? -480,
            stress: (r["stress"] as Double?).finiteOrNil ?? 0.0,
            score: r["score"],
            stressHrv: (r["stress_hrv"] as Double?).finiteOrNil,
            stressHr: (r["stress_hr"] as Double?).finiteOrNil,
            source: r["source"] as String? ?? "seed"
        )
    }

    // MARK: - Live On-Device Gold Materialization (Post-Sync)

    /// Recomputes and upserts daily Gold metrics for newly synced `bioDates` from live Silver HealthKit + COROS MCP streams.
    public func recomputeGoldNights(bioDates: [String]) async throws {
        let uniqueDates = Array(Set(bioDates)).sorted()
        guard !uniqueDates.isEmpty else { return }

        let registry = try await fetchModelRegistry()
        let existingRows: [DailyNightRow] = try await fetchAllDailyNights()
        var hrvHistory: [DailyHrvPoint] = existingRows.map {
            DailyHrvPoint(bioDate: $0.bioDate, hasMainSleep: $0.hasMainSleep, hrvMeanMs: $0.inSleepHrvMean)
        }
        var tzHistory: [DailyTimezoneObservation] = existingRows.map {
            DailyTimezoneObservation(bioDate: $0.bioDate, tzOffsetMin: $0.hasMainSleep ? $0.tzOffsetMin : nil)
        }
        var asleepHistory: [(bioDate: String, asleepMin: Double?)] = existingRows.map {
            ($0.bioDate, $0.mainSleepAsleepMin)
        }
        var nnHrHistory: [Double] = existingRows.compactMap { $0.nnHrBpm.finiteOrNil }
        var lastPdlmoHr: Double = existingRows.compactMap { $0.pdlmoHr }.last ?? registry.kronauerSeedState.pdlmoHr

        for bioDate in uniqueDates {
            let bundle = try await fetchNightIntradayBundle(bioDate: bioDate)
            let mainSegs = bundle.sleepSegments.filter { $0.segmentType == "main" }.sorted { $0.startUtcEpoch < $1.startUtcEpoch }
            let napSegs = bundle.sleepSegments.filter { $0.segmentType == "nap" }.sorted { $0.startUtcEpoch < $1.startUtcEpoch }
            let stagedBlocks = HealthKitSleepNormalization.resolveStagedOverlaps(
                bundle.sleepStageBlocks.filter(\.isStagedBlock)
            )

            let mainStart = mainSegs.first?.startUtcEpoch ?? stagedBlocks.first?.startUtcEpoch
            let mainEnd = mainSegs.last?.endUtcEpoch ?? stagedBlocks.last?.endUtcEpoch
            let tzOff = mainSegs.first?.tzOffsetMin
                ?? bundle.stressWindow.first?.tzOffsetMin
                ?? bundle.overnightHRV.first?.tzOffsetMin
                ?? stagedBlocks.first?.tzOffsetMin
                ?? (TimeZone.current.secondsFromGMT() / 60)

            let deepMin = stagedBlocks.filter { $0.stage == .deep }.reduce(0.0) { $0 + $1.durationMin }
            let lightMin = stagedBlocks.filter { $0.stage == .light }.reduce(0.0) { $0 + $1.durationMin }
            let remMin = stagedBlocks.filter { $0.stage == .rem }.reduce(0.0) { $0 + $1.durationMin }
            let awakeMin = stagedBlocks.filter { $0.stage == .awake }.reduce(0.0) { $0 + $1.durationMin }
            let stagedAsleep = deepMin + lightMin + remMin
            let stagedTotal = stagedAsleep + awakeMin

            let summaryTuple: (asleep: Double?, period: Double?, hrvRep: Double?, sleepHrMin: Double?, sleepHrAvg: Double?) = try await dbManager.read { db in
                let sRow = try Row.fetchOne(
                    db,
                    sql: "SELECT main_sleep_asleep_min, main_sleep_period_min, hrv_avg_reported_ms, sleep_hr_min_bpm, sleep_hr_avg_bpm FROM sleep_daily_summary WHERE bio_date = ?",
                    arguments: [bioDate]
                )
                let dhRow = try Row.fetchOne(
                    db,
                    sql: "SELECT sleep_hr_min_bpm, sleep_hr_avg_bpm FROM daily_health WHERE calendar_date = ?",
                    arguments: [bioDate]
                )
                let hrMin = (sRow?["sleep_hr_min_bpm"] as Double?).finiteOrNil
                    ?? (dhRow?["sleep_hr_min_bpm"] as Double?).finiteOrNil
                let hrAvg = (sRow?["sleep_hr_avg_bpm"] as Double?).finiteOrNil
                    ?? (dhRow?["sleep_hr_avg_bpm"] as Double?).finiteOrNil
                return (
                    (sRow?["main_sleep_asleep_min"] as Double?).finiteOrNil,
                    (sRow?["main_sleep_period_min"] as Double?).finiteOrNil,
                    (sRow?["hrv_avg_reported_ms"] as Double?).finiteOrNil,
                    hrMin,
                    hrAvg
                )
            }
            let summaryAsleep = summaryTuple.asleep
            let summaryPeriod = summaryTuple.period
            let summaryHrvRep = summaryTuple.hrvRep
            let fallbackSleepHrMin = summaryTuple.sleepHrMin
            let fallbackSleepHrAvg = summaryTuple.sleepHrAvg
            let napTotalMin: Double = napSegs.reduce(0.0) { $0 + ($1.durationAsleepMin ?? $1.durationPeriodMin) }

            let asleepMin: Double? = summaryAsleep ?? (stagedAsleep >= 60.0 ? stagedAsleep : nil)
            let periodMin: Double? = summaryPeriod ?? {
                if let s = mainStart, let e = mainEnd, e > s { return Double(e - s) / 60.0 }
                return stagedTotal > 0 ? stagedTotal : nil
            }()
            let hasMainSleep = (mainStart != nil && mainEnd != nil) && ((asleepMin ?? 0.0) >= 60.0 || !mainSegs.isEmpty)

            let onsetLocalHr: Double? = mainStart.map { Self.unwrappedLocalHour(epoch: $0, tzOffsetMin: tzOff) }
            let offsetLocalHr: Double? = {
                guard let e = mainEnd else { return nil }
                if let s = mainStart, let onset = onsetLocalHr, e > s {
                    return onset + Double(e - s) / 3600.0
                }
                return Self.unwrappedLocalHour(epoch: e, tzOffsetMin: tzOff)
            }()
            let midpointLocalHr: Double? = {
                guard let a = onsetLocalHr, let b = offsetLocalHr else { return nil }
                return (a + b) / 2.0
            }()

            var nnHrRes: NnHrResult? = nil
            var dipSlope: Double? = nil
            var antiphaseR: Double? = nil
            var lemursBinPct: Double? = nil
            var onsetStress: OnsetStressResult? = nil
            var inSleepStress: InSleepStressResult? = nil
            var inSleepHrvMean: Double? = nil
            var hrvSampleCount = 0

            if let s = mainStart, let e = mainEnd, e > s {
                // Promote any non-workout HealthKit HR inside the sleep window to `overnight_sleep` with exact `bio_date`
                try await dbManager.write { db in
                    try db.execute(
                        sql: """
                        UPDATE intraday_hr
                        SET context = 'overnight_sleep', bio_date = ?
                        WHERE ts_utc >= ? AND ts_utc <= ? AND context != 'workout'
                        """,
                        arguments: [bioDate, s, e]
                    )
                }

                let overnightHR = bundle.overnightHR.filter { $0.tsUtcEpoch >= s && $0.tsUtcEpoch <= e }
                let inSleepHrv = bundle.overnightHRV.filter { $0.tsUtcEpoch >= s && $0.tsUtcEpoch <= e }
                hrvSampleCount = inSleepHrv.count
                if !inSleepHrv.isEmpty {
                    inSleepHrvMean = (inSleepHrv.reduce(0.0) { $0 + $1.hrvMs } / Double(inSleepHrv.count)).finiteOrNil
                } else if let rep = summaryHrvRep {
                    inSleepHrvMean = rep
                }

                let unified = SleepPhysicsEngine.computeUnifiedOvernightMetrics(
                    hrSamples: overnightHR,
                    hrvSamples: inSleepHrv,
                    mainStartUtc: s,
                    mainEndUtc: e,
                    mainSegments: mainSegs.isEmpty ? nil : mainSegs
                )
                if unified.nnHrResult.nnHrBpm != nil {
                    nnHrRes = unified.nnHrResult
                } else if let mcpFloor = fallbackSleepHrMin, mcpFloor >= 30.0, mcpFloor <= 120.0 {
                    // Explicit COROS MCP `queryDailyHealthData` (`Sleep HR: Min`) fallback when overnight HR curve hasn't arrived yet.
                    // Keep `hasOvernightHr = false` & `sampleCount = 0` so Seesaw chart renders safe HRV-only state with SYNC HEALTH cue.
                    nnHrRes = NnHrResult(
                        nnHrBpm: mcpFloor,
                        isBelow50Floor: mcpFloor < SleepPhysicsEngine.saturationKinkBpm,
                        rawMinHrBpm: mcpFloor,
                        hrMeanBpm: fallbackSleepHrAvg,
                        sampleCount: 0,
                        hasOvernightHr: false
                    )
                } else {
                    nnHrRes = unified.nnHrResult
                }
                dipSlope = unified.hrDipSlopeFirst3h
                lemursBinPct = unified.lemursNadirBinPct
                antiphaseR = unified.hrHrvAntiphaseR

                onsetStress = SleepPhysicsEngine.computeOnsetStress60m(stressSamples: bundle.stressWindow, mainStartUtc: s)
                let effectiveMainSegs: [SleepSegmentRecord] = mainSegs.isEmpty
                    ? [SleepSegmentRecord(
                        segmentId: "\(bioDate)_main_1",
                        bioDate: bioDate,
                        corosWakeDate: bioDate,
                        segmentType: "main",
                        segmentIndex: 1,
                        startUtcEpoch: s,
                        endUtcEpoch: e,
                        tzOffsetMin: tzOff,
                        durationPeriodMin: Double(e - s) / 60.0
                    )]
                    : mainSegs
                inSleepStress = SleepPhysicsEngine.computeInSleepStressMean(
                    stressSamples: bundle.stressWindow,
                    mainSegments: effectiveMainSegs
                )
            }

            let cycles = SleepPhysicsEngine.computeLateC3C5RemMin(stagedBlocks: stagedBlocks)
            let markovH = SleepPhysicsEngine.computeMarkovEntropyRate(
                stagedBlocks: stagedBlocks,
                mainSleepPeriodMin: periodMin ?? stagedTotal
            )

            if let idx = hrvHistory.firstIndex(where: { $0.bioDate == bioDate }) {
                hrvHistory[idx] = DailyHrvPoint(bioDate: bioDate, hasMainSleep: hasMainSleep, hrvMeanMs: inSleepHrvMean)
            } else {
                hrvHistory.append(DailyHrvPoint(bioDate: bioDate, hasMainSleep: hasMainSleep, hrvMeanMs: inSleepHrvMean))
            }
            hrvHistory.sort { $0.bioDate < $1.bioDate }
            let hrvIdx = hrvHistory.firstIndex(where: { $0.bioDate == bioDate }) ?? (hrvHistory.count - 1)
            let rollingHrv = SleepPhysicsEngine.computeHrvRollingStats(dailyHrvSeries: Array(hrvHistory.prefix(hrvIdx + 1))).last

            if let idx = tzHistory.firstIndex(where: { $0.bioDate == bioDate }) {
                tzHistory[idx] = DailyTimezoneObservation(bioDate: bioDate, tzOffsetMin: hasMainSleep ? tzOff : nil)
            } else {
                tzHistory.append(DailyTimezoneObservation(bioDate: bioDate, tzOffsetMin: hasMainSleep ? tzOff : nil))
            }
            tzHistory.sort { $0.bioDate < $1.bioDate }
            let travelRes = SleepPhysicsEngine.detectTravelAndPostReturn(
                bioDate: bioDate,
                tzOffsetMin: hasMainSleep ? tzOff : nil,
                recentTzHistory: tzHistory
            )

            if let idx = asleepHistory.firstIndex(where: { $0.bioDate == bioDate }) {
                asleepHistory[idx] = (bioDate, asleepMin)
            } else {
                asleepHistory.append((bioDate, asleepMin))
            }
            asleepHistory.sort { $0.bioDate < $1.bioDate }
            let asleepIdx = asleepHistory.firstIndex(where: { $0.bioDate == bioDate }) ?? (asleepHistory.count - 1)
            let trailing3Asleep = Array(asleepHistory.prefix(asleepIdx + 1).suffix(3)).map(\.asleepMin)
            let sleepDebt3d = SleepPhysicsEngine.computeSleepDebt3dMin(recentAsleepMin: trailing3Asleep)

            let lr2Prob = CrashAndForecastEngine.predictLR2Strain3d(
                inSleepStress: inSleepStress?.mean,
                hrvZscore28d: rollingHrv?.hrvZscore28d,
                registry: registry
            )
            let lr5Prob = CrashAndForecastEngine.predictLR5NewOnset3d(
                inSleepStress: inSleepStress?.mean,
                hrvZscore28d: rollingHrv?.hrvZscore28d,
                hrvRmssdDiff7d: rollingHrv?.hrvRmssdDiff7d,
                hrDipSlope3h: dipSlope,
                isPostReturn: travelRes.isPostReturnWindow,
                registry: registry
            )
            let prevNn = nnHrHistory.last
            let roll7Nn: Double? = {
                let tail = nnHrHistory.suffix(7)
                guard !tail.isEmpty else { return nil }
                return tail.reduce(0.0, +) / Double(tail.count)
            }()
            let forecast = CrashAndForecastEngine.forecastTonightNnHr(
                prevNnHr: prevNn,
                nnHrRoll7: roll7Nn,
                lag0ActiveHr: nil,
                cycleTrimpLag0: 0.0,
                isPostReturn: travelRes.isPostReturnWindow,
                onsetStress60m: onsetStress?.mean,
                registry: registry
            )
            if let nn = nnHrRes?.nnHrBpm {
                nnHrHistory.append(nn)
            }

            let pdlmoNow: Double = {
                if let onset = onsetLocalHr, onset.isFinite {
                    let target = onset - 2.0
                    lastPdlmoHr = 0.80 * lastPdlmoHr + 0.20 * target
                }
                return lastPdlmoHr
            }()
            let mistimingHr = midpointLocalHr.map { $0 - registry.freeDayMidpointRefHr }
            let isStrain = (lr2Prob >= 0.45)

            // Freeze immutable Sendable copies for Swift 6 write closure
            let nnHrFinal = nnHrRes
            let dipSlopeFinal = dipSlope
            let antiphaseRFinal = antiphaseR
            let lemursBinPctFinal = lemursBinPct
            let onsetStressFinal = onsetStress
            let inSleepStressFinal = inSleepStress
            let inSleepHrvMeanFinal = inSleepHrvMean
            let hrvSampleCountFinal = hrvSampleCount

            try await dbManager.write { db in
                try db.execute(
                    sql: """
                    INSERT INTO gold_night_features (
                      bio_date, has_main_sleep, is_split_main_sleep, main_segment_count, nap_segment_count,
                      main_start_utc, main_end_utc, tz_offset_min,
                      sleep_onset_local_hr, sleep_offset_local_hr, sleep_midpoint_local_hr,
                      main_sleep_asleep_min, main_sleep_period_min, nap_total_min,
                      sleep_debt_3d_min, deep_pct, light_pct, rem_pct, awake_min,
                      in_sleep_stress_mean, in_sleep_stress_n,
                      in_sleep_hrv_mean, in_sleep_hrv_n_samples, hrv_zscore_28d,
                      onset_stress_60m_mean, onset_stress_60m_samples, wear_regime,
                      has_timed_hypnogram, sleep_debt_redline_250, sleep_debt_redline_300
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'sleep_and_workouts_only', ?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      has_main_sleep = excluded.has_main_sleep,
                      main_start_utc = COALESCE(excluded.main_start_utc, gold_night_features.main_start_utc),
                      main_end_utc = COALESCE(excluded.main_end_utc, gold_night_features.main_end_utc),
                      tz_offset_min = COALESCE(excluded.tz_offset_min, gold_night_features.tz_offset_min),
                      sleep_onset_local_hr = COALESCE(excluded.sleep_onset_local_hr, gold_night_features.sleep_onset_local_hr),
                      sleep_offset_local_hr = COALESCE(excluded.sleep_offset_local_hr, gold_night_features.sleep_offset_local_hr),
                      sleep_midpoint_local_hr = COALESCE(excluded.sleep_midpoint_local_hr, gold_night_features.sleep_midpoint_local_hr),
                      main_sleep_asleep_min = COALESCE(excluded.main_sleep_asleep_min, gold_night_features.main_sleep_asleep_min),
                      main_sleep_period_min = COALESCE(excluded.main_sleep_period_min, gold_night_features.main_sleep_period_min),
                      nap_total_min = excluded.nap_total_min,
                      sleep_debt_3d_min = COALESCE(excluded.sleep_debt_3d_min, gold_night_features.sleep_debt_3d_min),
                      in_sleep_stress_mean = COALESCE(excluded.in_sleep_stress_mean, gold_night_features.in_sleep_stress_mean),
                      in_sleep_stress_n = excluded.in_sleep_stress_n,
                      in_sleep_hrv_mean = COALESCE(excluded.in_sleep_hrv_mean, gold_night_features.in_sleep_hrv_mean),
                      in_sleep_hrv_n_samples = excluded.in_sleep_hrv_n_samples,
                      hrv_zscore_28d = COALESCE(excluded.hrv_zscore_28d, gold_night_features.hrv_zscore_28d),
                      onset_stress_60m_mean = COALESCE(excluded.onset_stress_60m_mean, gold_night_features.onset_stress_60m_mean),
                      onset_stress_60m_samples = excluded.onset_stress_60m_samples,
                      has_timed_hypnogram = excluded.has_timed_hypnogram
                    """,
                    arguments: [
                        bioDate, hasMainSleep ? 1 : 0, mainSegs.count > 1 ? 1 : 0, mainSegs.count, napSegs.count,
                        mainStart, mainEnd, tzOff,
                        onsetLocalHr.finiteOrNil, offsetLocalHr.finiteOrNil, midpointLocalHr.finiteOrNil,
                        asleepMin.finiteOrNil, periodMin.finiteOrNil, napTotalMin.finiteOrNil,
                        sleepDebt3d.finiteOrNil,
                        stagedTotal > 0 ? (100.0 * deepMin / stagedTotal).finiteOrNil : nil,
                        stagedTotal > 0 ? (100.0 * lightMin / stagedTotal).finiteOrNil : nil,
                        stagedTotal > 0 ? (100.0 * remMin / stagedTotal).finiteOrNil : nil,
                        stagedTotal > 0 ? awakeMin.finiteOrNil : nil,
                        inSleepStressFinal?.mean.finiteOrNil, inSleepStressFinal?.sampleCount ?? 0,
                        inSleepHrvMeanFinal.finiteOrNil, hrvSampleCountFinal, rollingHrv?.hrvZscore28d.finiteOrNil,
                        onsetStressFinal?.mean.finiteOrNil, onsetStressFinal?.sampleCount ?? 0,
                        stagedBlocks.isEmpty ? 0 : 1,
                        (sleepDebt3d ?? 0) >= 250.0 ? 1 : 0,
                        (sleepDebt3d ?? 0) >= 300.0 ? 1 : 0,
                    ]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_hr_nadir_kinetics (
                      bio_date, has_overnight_hr, hr_sample_count, hr_mean_bpm, raw_min_hr_bpm, nn_hr_bpm, hr_dip_slope_first_3h
                    ) VALUES (?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      has_overnight_hr = excluded.has_overnight_hr,
                      hr_sample_count = excluded.hr_sample_count,
                      hr_mean_bpm = COALESCE(excluded.hr_mean_bpm, gold_hr_nadir_kinetics.hr_mean_bpm),
                      raw_min_hr_bpm = COALESCE(excluded.raw_min_hr_bpm, gold_hr_nadir_kinetics.raw_min_hr_bpm),
                      nn_hr_bpm = COALESCE(excluded.nn_hr_bpm, gold_hr_nadir_kinetics.nn_hr_bpm),
                      hr_dip_slope_first_3h = COALESCE(excluded.hr_dip_slope_first_3h, gold_hr_nadir_kinetics.hr_dip_slope_first_3h)
                    """,
                    arguments: [
                        bioDate, (nnHrFinal?.hasOvernightHr ?? false) ? 1 : 0,
                        nnHrFinal?.sampleCount ?? 0, nnHrFinal?.hrMeanBpm.finiteOrNil,
                        nnHrFinal?.rawMinHrBpm.finiteOrNil, nnHrFinal?.nnHrBpm.finiteOrNil, dipSlopeFinal.finiteOrNil,
                    ]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_ultradian_waves (bio_date, has_ultradian_hrv, hr_hrv_antiphase_r)
                    VALUES (?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      has_ultradian_hrv = excluded.has_ultradian_hrv,
                      hr_hrv_antiphase_r = COALESCE(excluded.hr_hrv_antiphase_r, gold_ultradian_waves.hr_hrv_antiphase_r)
                    """,
                    arguments: [bioDate, hrvSampleCountFinal >= 18 ? 1 : 0, antiphaseRFinal.finiteOrNil]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_sleep_architecture_ste (
                      bio_date, has_complete_stages, staged_total_min, staged_asleep_min, deep_min, light_min, rem_min, awake_block_min
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      has_complete_stages = excluded.has_complete_stages,
                      staged_total_min = excluded.staged_total_min,
                      staged_asleep_min = excluded.staged_asleep_min,
                      deep_min = excluded.deep_min,
                      light_min = excluded.light_min,
                      rem_min = excluded.rem_min,
                      awake_block_min = excluded.awake_block_min
                    """,
                    arguments: [
                        bioDate, stagedTotal >= 180.0 ? 1 : 0,
                        stagedTotal > 0 ? stagedTotal : nil, stagedAsleep > 0 ? stagedAsleep : nil,
                        stagedTotal > 0 ? deepMin : nil, stagedTotal > 0 ? lightMin : nil,
                        stagedTotal > 0 ? remMin : nil, stagedTotal > 0 ? awakeMin : nil,
                    ]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_sleep_cycles_and_naps (
                      bio_date, has_cycles, n_complete_cycles, early_c1_c2_deep_min, late_c3_c5_rem_min,
                      has_nap, nap_count, nap_total_min
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      has_cycles = excluded.has_cycles,
                      n_complete_cycles = excluded.n_complete_cycles,
                      early_c1_c2_deep_min = COALESCE(excluded.early_c1_c2_deep_min, gold_sleep_cycles_and_naps.early_c1_c2_deep_min),
                      late_c3_c5_rem_min = COALESCE(excluded.late_c3_c5_rem_min, gold_sleep_cycles_and_naps.late_c3_c5_rem_min),
                      has_nap = excluded.has_nap,
                      nap_count = excluded.nap_count,
                      nap_total_min = excluded.nap_total_min
                    """,
                    arguments: [
                        bioDate, cycles.hasCycles ? 1 : 0, cycles.completeCycleCount,
                        cycles.earlyC1C2DeepMin.finiteOrNil, cycles.lateC3C5RemMin.finiteOrNil,
                        napSegs.isEmpty ? 0 : 1, napSegs.count, napTotalMin.finiteOrNil,
                    ]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_stage_transitions_stp (bio_date, has_stp, markov_entropy_rate)
                    VALUES (?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      has_stp = excluded.has_stp,
                      markov_entropy_rate = COALESCE(excluded.markov_entropy_rate, gold_stage_transitions_stp.markov_entropy_rate)
                    """,
                    arguments: [bioDate, markovH != nil ? 1 : 0, markovH.finiteOrNil]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_v8_sri_prewake (bio_date, has_sri_vector, lemurs_nadir_bin_pct)
                    VALUES (?, 0, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      lemurs_nadir_bin_pct = COALESCE(excluded.lemurs_nadir_bin_pct, gold_v8_sri_prewake.lemurs_nadir_bin_pct)
                    """,
                    arguments: [bioDate, lemursBinPctFinal.finiteOrNil]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_v8_saturation_cv (bio_date, has_saturation_metrics, is_below_50bpm_nadir, rmssd_cv_7d)
                    VALUES (?, ?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      is_below_50bpm_nadir = excluded.is_below_50bpm_nadir,
                      rmssd_cv_7d = COALESCE(excluded.rmssd_cv_7d, gold_v8_saturation_cv.rmssd_cv_7d)
                    """,
                    arguments: [
                        bioDate, (nnHrFinal?.nnHrBpm != nil) ? 1 : 0,
                        (nnHrFinal?.isBelow50Floor ?? false) ? 1 : 0,
                        rollingHrv?.rmssdCv7d.finiteOrNil,
                    ]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_travel_jetlag (
                      bio_date, tz_offset_min, sf_expected_offset_min, is_us_dst_transition,
                      is_sf_home_night, is_travel_away, days_since_return, is_post_return_window, overlaps_strain_trough
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      tz_offset_min = excluded.tz_offset_min,
                      is_sf_home_night = excluded.is_sf_home_night,
                      is_travel_away = excluded.is_travel_away,
                      days_since_return = excluded.days_since_return,
                      is_post_return_window = excluded.is_post_return_window
                    """,
                    arguments: [
                        bioDate, hasMainSleep ? tzOff : nil, travelRes.sfExpectedOffsetMin,
                        0, !travelRes.isTravelAway ? 1 : 0,
                        travelRes.isTravelAway ? 1 : 0, travelRes.daysSinceReturn,
                        travelRes.isPostReturnWindow ? 1 : 0, isStrain ? 1 : 0,
                    ]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_kronauer_circadian (bio_date, has_main_sleep, is_gap_propagated, cbt_min_hr, pdlmo_hr, oscillator_amplitude)
                    VALUES (?, ?, ?, ?, ?, 1.0)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      has_main_sleep = excluded.has_main_sleep,
                      cbt_min_hr = excluded.cbt_min_hr,
                      pdlmo_hr = excluded.pdlmo_hr
                    """,
                    arguments: [bioDate, hasMainSleep ? 1 : 0, hasMainSleep ? 0 : 1, (pdlmoNow + 7.0).finiteOrNil, pdlmoNow.finiteOrNil]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_cpd_metrics (bio_date, dow, is_weekend_night, free_day_midpoint_ref_hr, mistiming_hr, abs_mistiming_hr)
                    VALUES (?, 0, 0, ?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      mistiming_hr = COALESCE(excluded.mistiming_hr, gold_cpd_metrics.mistiming_hr),
                      abs_mistiming_hr = COALESCE(excluded.abs_mistiming_hr, gold_cpd_metrics.abs_mistiming_hr)
                    """,
                    arguments: [bioDate, registry.freeDayMidpointRefHr, mistimingHr.finiteOrNil, mistimingHr.map(abs).finiteOrNil]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_v9_ml_crash_and_twins (
                      bio_date, has_main_sleep, is_strain_trough, hrv_rmssd_diff_7d, oof_prob_strain3d_lr2, oof_prob_onset7d_lr_full
                    ) VALUES (?, ?, ?, ?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      has_main_sleep = excluded.has_main_sleep,
                      is_strain_trough = excluded.is_strain_trough,
                      hrv_rmssd_diff_7d = COALESCE(excluded.hrv_rmssd_diff_7d, gold_v9_ml_crash_and_twins.hrv_rmssd_diff_7d),
                      oof_prob_strain3d_lr2 = excluded.oof_prob_strain3d_lr2,
                      oof_prob_onset7d_lr_full = excluded.oof_prob_onset7d_lr_full
                    """,
                    arguments: [
                        bioDate, hasMainSleep ? 1 : 0, isStrain ? 1 : 0,
                        rollingHrv?.hrvRmssdDiff7d.finiteOrNil, lr2Prob.finiteOrNil, lr5Prob.finiteOrNil,
                    ]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_regimes (bio_date, regime_id, regime_label, regime_prob, is_strain_trough)
                    VALUES (?, ?, ?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      regime_label = excluded.regime_label,
                      is_strain_trough = excluded.is_strain_trough
                    """,
                    arguments: [bioDate, isStrain ? 3 : 0, isStrain ? "Sympathetic Strain" : "Baseline", lr2Prob.finiteOrNil ?? 0.1, isStrain ? 1 : 0]
                )

                try db.execute(
                    sql: """
                    INSERT INTO gold_v8_sport_impulse_forecast (bio_date, has_main_sleep, pred_nn_hr_ridge_exp)
                    VALUES (?, ?, ?)
                    ON CONFLICT(bio_date) DO UPDATE SET
                      has_main_sleep = excluded.has_main_sleep,
                      pred_nn_hr_ridge_exp = excluded.pred_nn_hr_ridge_exp
                    """,
                    arguments: [bioDate, hasMainSleep ? 1 : 0, forecast.predictedBpm.finiteOrNil]
                )
            }
        }

        // Idempotent on-device continual learning step for any newly recomputed worn nights.
        try? await ExpertsOrchestrator.applyOnlineUpdateIfNew(repository: self, bioDates: bioDates)
    }

    private static func unwrappedLocalHour(epoch: Int64, tzOffsetMin: Int) -> Double {
        let localSec = epoch + Int64(tzOffsetMin * 60)
        var secOfDay = Int(localSec % 86400)
        if secOfDay < 0 { secOfDay += 86400 }
        let hr = Double(secOfDay) / 3600.0
        return hr < 12.0 ? (hr + 24.0) : hr
    }

    // MARK: - v10 Body Reviews & On-Device Expert Online State (Section 3.3)

    /// Returns the `workout_id` of the newest running workout (`road_run`, `trail_run`, `track_run`, or `sport = 'running'`).
    public func mostRecentRunWorkoutId() async throws -> String? {
        try await dbManager.read { db in
            try String.fetchOne(
                db,
                sql: """
                SELECT workout_id
                FROM workouts
                WHERE LOWER(sport) = 'running'
                   OR LOWER(sub_sport) IN ('road_run', 'trail_run', 'track_run')
                ORDER BY start_utc DESC
                LIMIT 1
                """
            )
        }
    }

    public func fetchBodyReview(workoutId: String) async throws -> BodyReviewRecord? {
        try await dbManager.read { db in
            guard try db.tableExists("body_reviews") else { return nil }
            guard let row = try Row.fetchOne(
                db,
                sql: """
                SELECT workout_id, sport_type, completed_at, front_regions_json, back_regions_json,
                       doctor_diagnosis_json, review_version, updated_at
                FROM body_reviews
                WHERE workout_id = ?
                """,
                arguments: [workoutId]
            ) else {
                return nil
            }
            return Self.mapBodyReviewRow(row)
        }
    }

    public func fetchReviewedWorkoutIds() async throws -> Set<String> {
        try await dbManager.read { db in
            guard try db.tableExists("body_reviews") else { return [] }
            let ids = try String.fetchAll(db, sql: "SELECT workout_id FROM body_reviews")
            return Set(ids)
        }
    }

    public func fetchRecentBodyReviews(limit: Int = 20) async throws -> [BodyReviewRecord] {
        try await dbManager.read { db in
            guard try db.tableExists("body_reviews") else { return [] }
            let rows = try Row.fetchAll(
                db,
                sql: """
                SELECT workout_id, sport_type, completed_at, front_regions_json, back_regions_json,
                       doctor_diagnosis_json, review_version, updated_at
                FROM body_reviews
                ORDER BY completed_at DESC
                LIMIT ?
                """,
                arguments: [max(1, limit)]
            )
            return rows.map(Self.mapBodyReviewRow)
        }
    }

    public func upsertBodyReview(_ review: BodyReviewRecord) async throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let frontJson = String(data: try encoder.encode(review.frontRegions), encoding: .utf8) ?? "[]"
        let backJson = String(data: try encoder.encode(review.backRegions), encoding: .utf8) ?? "[]"
        let diagnosisJson: String? = try review.doctorDiagnosis.map {
            String(data: try encoder.encode($0), encoding: .utf8) ?? ""
        }

        try await dbManager.write { db in
            try DatabaseManager.ensureV10Tables(in: db)
            try db.execute(
                sql: """
                INSERT INTO body_reviews (
                  workout_id, sport_type, completed_at, front_regions_json, back_regions_json,
                  doctor_diagnosis_json, review_version, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(workout_id) DO UPDATE SET
                  sport_type = excluded.sport_type,
                  completed_at = excluded.completed_at,
                  front_regions_json = excluded.front_regions_json,
                  back_regions_json = excluded.back_regions_json,
                  doctor_diagnosis_json = COALESCE(excluded.doctor_diagnosis_json, body_reviews.doctor_diagnosis_json),
                  review_version = excluded.review_version,
                  updated_at = excluded.updated_at
                """,
                arguments: [
                    review.workoutId,
                    review.sportType,
                    review.completedAtEpoch,
                    frontJson,
                    backJson,
                    diagnosisJson,
                    review.reviewVersion,
                    review.updatedAtEpoch,
                ]
            )
        }
    }

    public func fetchExpertOnlineState(expertId: String) async throws -> ExpertOnlineStateRecord? {
        try await dbManager.read { db in
            guard try db.tableExists("expert_online_state") else { return nil }
            guard let row = try Row.fetchOne(
                db,
                sql: """
                SELECT expert_id, state_json, sample_count, last_target_date, updated_at
                FROM expert_online_state
                WHERE expert_id = ?
                """,
                arguments: [expertId]
            ) else {
                return nil
            }
            return Self.mapExpertOnlineStateRow(row)
        }
    }

    public func fetchAllExpertOnlineStates() async throws -> [String: ExpertOnlineStateRecord] {
        try await dbManager.read { db in
            guard try db.tableExists("expert_online_state") else { return [:] }
            let rows = try Row.fetchAll(
                db,
                sql: "SELECT expert_id, state_json, sample_count, last_target_date, updated_at FROM expert_online_state"
            )
            var out: [String: ExpertOnlineStateRecord] = [:]
            for r in rows {
                let rec = Self.mapExpertOnlineStateRow(r)
                out[rec.expertId] = rec
            }
            return out
        }
    }

    public func fetchAllExpertOnlinePayloads() async throws -> [String: ExpertOnlineStatePayload] {
        let records = try await fetchAllExpertOnlineStates()
        var out: [String: ExpertOnlineStatePayload] = [:]
        for (expertId, rec) in records {
            out[expertId] = ExpertsOrchestrator.decodePayload(from: rec, expertId: expertId)
        }
        return out
    }

    public func upsertExpertOnlineState(_ record: ExpertOnlineStateRecord) async throws {
        try await dbManager.write { db in
            try DatabaseManager.ensureV10Tables(in: db)
            try db.execute(
                sql: """
                INSERT INTO expert_online_state (
                  expert_id, state_json, sample_count, last_target_date, updated_at
                ) VALUES (?, ?, ?, ?, ?)
                ON CONFLICT(expert_id) DO UPDATE SET
                  state_json = excluded.state_json,
                  sample_count = excluded.sample_count,
                  last_target_date = COALESCE(excluded.last_target_date, expert_online_state.last_target_date),
                  updated_at = excluded.updated_at
                """,
                arguments: [
                    record.expertId,
                    record.stateJson,
                    record.sampleCount,
                    record.lastTargetDate,
                    record.updatedAtEpoch,
                ]
            )
        }
    }

    private static func mapBodyReviewRow(_ row: Row) -> BodyReviewRecord {
        let decoder = JSONDecoder()
        let frontStr: String = row["front_regions_json"] ?? "[]"
        let backStr: String = row["back_regions_json"] ?? "[]"
        let diagStr: String? = row["doctor_diagnosis_json"]

        let front = frontStr.data(using: .utf8).flatMap { try? decoder.decode([BodyRegionSelection].self, from: $0) } ?? []
        let back = backStr.data(using: .utf8).flatMap { try? decoder.decode([BodyRegionSelection].self, from: $0) } ?? []
        let diag = diagStr?.data(using: .utf8).flatMap { try? decoder.decode(SportsDoctorDiagnosis.self, from: $0) }

        return BodyReviewRecord(
            workoutId: row["workout_id"],
            sportType: row["sport_type"],
            completedAtEpoch: row["completed_at"],
            frontRegions: front,
            backRegions: back,
            doctorDiagnosis: diag,
            reviewVersion: row["review_version"] ?? 1,
            updatedAtEpoch: row["updated_at"]
        )
    }

    private static func mapExpertOnlineStateRow(_ row: Row) -> ExpertOnlineStateRecord {
        ExpertOnlineStateRecord(
            expertId: row["expert_id"],
            stateJson: row["state_json"],
            sampleCount: row["sample_count"] ?? 0,
            lastTargetDate: row["last_target_date"],
            updatedAtEpoch: row["updated_at"]
        )
    }
}
