import Foundation

// MARK: - Finite Numeric Sanitization Invariant

public extension Double {
    /// Guarantees zero NaN / ±Infinity ever enter SQLite, JSON, or SwiftUI geometry.
    @inlinable
    var finiteOrNil: Double? {
        isFinite ? self : nil
    }
}

public extension Optional where Wrapped == Double {
    @inlinable
    var finiteOrNil: Double? {
        guard let value = self, value.isFinite else { return nil }
        return value
    }
}

// MARK: - Watch-Timezone Formatting Helper

public enum WatchClock {
    /// Creates a fixed-offset TimeZone from recorded COROS watch `tz_offset_min`.
    /// NEVER implicitly uses `Calendar.current` for historical sleep or workout clocks.
    public static func timeZone(offsetMinutes: Int?) -> TimeZone {
        TimeZone(secondsFromGMT: (offsetMinutes ?? -480) * 60) ?? TimeZone(secondsFromGMT: -28800)!
    }

    public static func formatHHMM(epochSeconds: Int64, tzOffsetMin: Int?) -> String {
        let date = Date(timeIntervalSince1970: Double(epochSeconds))
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone(offsetMinutes: tzOffsetMin)
        let comps = cal.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", comps.hour ?? 0, comps.minute ?? 0)
    }

    public static func formatUnwrappedHourHHMM(_ unwrappedHr: Double) -> String {
        guard unwrappedHr.isFinite else { return "--:--" }
        var totalMin = Int((unwrappedHr * 60.0).rounded()) % (24 * 60)
        if totalMin < 0 { totalMin += 24 * 60 }
        return String(format: "%02d:%02d", totalMin / 60, totalMin % 60)
    }

    public static func format12HourClock(_ unwrappedHr: Double) -> String {
        guard unwrappedHr.isFinite else { return "--:--" }
        var totalMin = Int((unwrappedHr * 60.0).rounded()) % (24 * 60)
        if totalMin < 0 { totalMin += 24 * 60 }
        let h24 = totalMin / 60
        let m = totalMin % 60
        let ampm = h24 >= 12 ? "PM" : "AM"
        let h12 = h24 % 12 == 0 ? 12 : h24 % 12
        return String(format: "%d:%02d %@", h12, m, ampm)
    }
}

// MARK: - Core Enums

public enum SleepStage: String, Codable, Sendable, CaseIterable {
    case deep
    case light
    case rem
    case awake
    case inBed = "in_bed"
    case asleepUnspecified = "asleep_unspecified"

    public var isStaged: Bool {
        switch self {
        case .deep, .light, .rem, .awake: return true
        case .inBed, .asleepUnspecified: return false
        }
    }
}

public enum HRContext: String, Codable, Sendable {
    case overnightSleep = "overnight_sleep"
    case workout
    case otherWorn = "other_worn"
}

public enum SportSubType: String, Codable, Sendable, CaseIterable {
    case roadRun = "road_run"
    case trackRun = "track_run"
    case trailRun = "trail_run"
    case openWaterSwim = "open_water_swim"
    case roadCycling = "road_cycling"
    case hike
    case walk
    case boxing
    case other

    public var modalityGroup: String {
        switch self {
        case .roadRun, .trailRun: return "road_trail_run"
        case .trackRun: return "track_run"
        case .openWaterSwim: return "open_water_swim"
        case .roadCycling: return "road_cycling"
        case .hike, .walk, .boxing, .other: return "other"
        }
    }

    public var displayName: String {
        switch self {
        case .roadRun: return "Road Run"
        case .trackRun: return "Track Run"
        case .trailRun: return "Trail Run"
        case .openWaterSwim: return "SF Bay Swim"
        case .roadCycling: return "Road Cycling"
        case .hike: return "Hike"
        case .walk: return "Walk"
        case .boxing: return "Boxing"
        case .other: return "Workout"
        }
    }
}

public enum SeesawState: String, Codable, Sendable {
    case calm
    case normal
    case reactive

    public static func classify(antiphaseR: Double?) -> SeesawState? {
        guard let r = antiphaseR.finiteOrNil else { return nil }
        if r > -0.25 { return .calm }
        if r < -0.50 { return .reactive }
        return .normal
    }
}

public enum EquilibriumZone: String, Codable, Sendable {
    case calm
    case driftWatch = "drift_watch"
    case perimeterWarning = "perimeter_warning"
    case activeCrash = "active_crash"
}

public enum TrimRedlineBand: String, Codable, Sendable {
    case safeLt140 = "safe_lt140"
    case caution140To199 = "caution_140_199"
    case redlineGe200 = "redline_ge200"

    public static func classify(trimp: Double?) -> TrimRedlineBand {
        guard let t = trimp.finiteOrNil else { return .safeLt140 }
        if t >= 200.0 { return .redlineGe200 }
        if t >= 140.0 { return .caution140To199 }
        return .safeLt140
    }
}

// MARK: - Silver Telemetry Records

public struct IntradayHRSample: Codable, Sendable, Equatable {
    public let tsUtcEpoch: Int64
    public let hrBpm: Double
    public let context: HRContext
    public let bioDate: String?
    public let workoutId: String?
    public let tzOffsetMin: Int
    public let sourceName: String

    public init(
        tsUtcEpoch: Int64,
        hrBpm: Double,
        context: HRContext,
        bioDate: String? = nil,
        workoutId: String? = nil,
        tzOffsetMin: Int,
        sourceName: String = "COROS"
    ) {
        self.tsUtcEpoch = tsUtcEpoch
        self.hrBpm = hrBpm
        self.context = context
        self.bioDate = bioDate
        self.workoutId = workoutId
        self.tzOffsetMin = tzOffsetMin
        self.sourceName = sourceName
    }
}

public struct IntradayHRVSample: Codable, Sendable, Equatable {
    public let tsUtcEpoch: Int64
    public let tzOffsetMin: Int
    public let corosWakeDate: String?
    public let hrvMs: Double
    public let status: Int?
    public let confidence: Double?
    public let source: String

    public init(
        tsUtcEpoch: Int64,
        tzOffsetMin: Int,
        corosWakeDate: String? = nil,
        hrvMs: Double,
        status: Int? = nil,
        confidence: Double? = nil,
        source: String = "mcp_live"
    ) {
        self.tsUtcEpoch = tsUtcEpoch
        self.tzOffsetMin = tzOffsetMin
        self.corosWakeDate = corosWakeDate
        self.hrvMs = hrvMs
        self.status = status
        self.confidence = confidence
        self.source = source
    }
}

public struct IntradayStressSample: Codable, Sendable, Equatable {
    public let tsUtcEpoch: Int64
    public let tzOffsetMin: Int
    public let stress: Double
    public let score: Int?
    public let stressHrv: Double?
    public let stressHr: Double?
    public let source: String

    public init(
        tsUtcEpoch: Int64,
        tzOffsetMin: Int,
        stress: Double,
        score: Int? = nil,
        stressHrv: Double? = nil,
        stressHr: Double? = nil,
        source: String = "mcp_live"
    ) {
        self.tsUtcEpoch = tsUtcEpoch
        self.tzOffsetMin = tzOffsetMin
        self.stress = stress
        self.score = score
        self.stressHrv = stressHrv
        self.stressHr = stressHr
        self.source = source
    }
}

public struct SleepSegmentRecord: Codable, Sendable, Equatable {
    public let segmentId: String
    public let bioDate: String
    public let corosWakeDate: String
    public let segmentType: String // "main" | "nap"
    public let segmentIndex: Int
    public let startUtcEpoch: Int64
    public let endUtcEpoch: Int64
    public let tzOffsetMin: Int
    public let durationPeriodMin: Double
    public let durationAsleepMin: Double?
    public let yearRepaired: Bool
    public let source: String

    public init(
        segmentId: String,
        bioDate: String,
        corosWakeDate: String,
        segmentType: String,
        segmentIndex: Int,
        startUtcEpoch: Int64,
        endUtcEpoch: Int64,
        tzOffsetMin: Int,
        durationPeriodMin: Double,
        durationAsleepMin: Double? = nil,
        yearRepaired: Bool = false,
        source: String = "mcp_live"
    ) {
        self.segmentId = segmentId
        self.bioDate = bioDate
        self.corosWakeDate = corosWakeDate
        self.segmentType = segmentType
        self.segmentIndex = segmentIndex
        self.startUtcEpoch = startUtcEpoch
        self.endUtcEpoch = endUtcEpoch
        self.tzOffsetMin = tzOffsetMin
        self.durationPeriodMin = durationPeriodMin
        self.durationAsleepMin = durationAsleepMin
        self.yearRepaired = yearRepaired
        self.source = source
    }
}

public struct SleepStageBlockRecord: Codable, Sendable, Equatable {
    public let blockId: String
    public let bioDate: String
    public let stage: SleepStage
    public let isStagedBlock: Bool
    public let isInMainSegment: Bool
    public let startUtcEpoch: Int64
    public let endUtcEpoch: Int64
    public let tzOffsetMin: Int
    public let durationMin: Double
    public let sourceName: String

    public init(
        blockId: String,
        bioDate: String,
        stage: SleepStage,
        isStagedBlock: Bool,
        isInMainSegment: Bool,
        startUtcEpoch: Int64,
        endUtcEpoch: Int64,
        tzOffsetMin: Int,
        durationMin: Double,
        sourceName: String = "COROS"
    ) {
        self.blockId = blockId
        self.bioDate = bioDate
        self.stage = stage
        self.isStagedBlock = isStagedBlock
        self.isInMainSegment = isInMainSegment
        self.startUtcEpoch = startUtcEpoch
        self.endUtcEpoch = endUtcEpoch
        self.tzOffsetMin = tzOffsetMin
        self.durationMin = durationMin
        self.sourceName = sourceName
    }
}

// MARK: - 1-Hz Workout Telemetry Columnar Bundle

public struct Telemetry1HzSeries: Sendable, Equatable {
    public let t0UtcEpoch: Int64
    public let dtRelSec: [Int16]
    public let tRelSec: [Int]
    public let heartRateBpm: [Double?]
    public let speedMps: [Double?]
    public let effortPaceMps: [Double?]
    public let cadence: [Double?]
    public let stanceTimeMs: [Double?]
    public let verticalOscMm: [Double?]
    public let verticalRatioPct: [Double?]
    public let stepLengthMm: [Double?]
    public let powerW: [Double?]
    public let altitudeM: [Double?]
    public let distanceM: [Double?]
    public let temperatureC: [Double?]

    public var count: Int { tRelSec.count }

    public init(
        t0UtcEpoch: Int64,
        dtRelSec: [Int16],
        tRelSec: [Int],
        heartRateBpm: [Double?],
        speedMps: [Double?],
        effortPaceMps: [Double?],
        cadence: [Double?],
        stanceTimeMs: [Double?],
        verticalOscMm: [Double?],
        verticalRatioPct: [Double?],
        stepLengthMm: [Double?],
        powerW: [Double?],
        altitudeM: [Double?],
        distanceM: [Double?],
        temperatureC: [Double?]
    ) {
        self.t0UtcEpoch = t0UtcEpoch
        self.dtRelSec = dtRelSec
        self.tRelSec = tRelSec
        self.heartRateBpm = heartRateBpm
        self.speedMps = speedMps
        self.effortPaceMps = effortPaceMps
        self.cadence = cadence
        self.stanceTimeMs = stanceTimeMs
        self.verticalOscMm = verticalOscMm
        self.verticalRatioPct = verticalRatioPct
        self.stepLengthMm = stepLengthMm
        self.powerW = powerW
        self.altitudeM = altitudeM
        self.distanceM = distanceM
        self.temperatureC = temperatureC
    }
}

public struct GPSPoint: Codable, Sendable, Equatable {
    public let lat: Double
    public let lon: Double

    public init(lat: Double, lon: Double) {
        self.lat = lat
        self.lon = lon
    }
}

public struct GPSBoundingBox: Codable, Sendable, Equatable {
    public let minLat: Double
    public let maxLat: Double
    public let minLon: Double
    public let maxLon: Double

    public init(minLat: Double, maxLat: Double, minLon: Double, maxLon: Double) {
        self.minLat = minLat
        self.maxLat = maxLat
        self.minLon = minLon
        self.maxLon = maxLon
    }
}

// MARK: - Locked Model Registry Contracts

public struct LogisticModelWeights: Codable, Sendable, Equatable {
    public let features: [String]
    public let imputeMedians: [Double]
    public let scalerMeans: [Double]
    public let scalerSds: [Double]
    public let intercept: Double
    public let coefStd: [Double]

    enum CodingKeys: String, CodingKey {
        case features
        case imputeMedians = "impute_medians"
        case scalerMeans = "scaler_means"
        case scalerSds = "scaler_sds"
        case intercept
        case coefStd = "coef_std"
    }

    public init(
        features: [String],
        imputeMedians: [Double],
        scalerMeans: [Double],
        scalerSds: [Double],
        intercept: Double,
        coefStd: [Double]
    ) {
        self.features = features
        self.imputeMedians = imputeMedians
        self.scalerMeans = scalerMeans
        self.scalerSds = scalerSds
        self.intercept = intercept
        self.coefStd = coefStd
    }
}

public struct KronauerSeedState: Codable, Sendable, Equatable {
    public let bioDate: String
    public let x: Double
    public let xc: Double
    public let n: Double
    public let cbtMinHr: Double
    public let pdlmoHr: Double
    public let oscillatorAmplitude: Double
    public let phiRefHr: Double
    public let pdlmoOffsetHr: Double

    enum CodingKeys: String, CodingKey {
        case bioDate = "bio_date"
        case x, xc, n
        case cbtMinHr = "cbt_min_hr"
        case pdlmoHr = "pdlmo_hr"
        case oscillatorAmplitude = "oscillator_amplitude"
        case phiRefHr = "phi_ref_hr"
        case pdlmoOffsetHr = "pdlmo_offset_hr"
    }

    public init(
        bioDate: String,
        x: Double,
        xc: Double,
        n: Double,
        cbtMinHr: Double,
        pdlmoHr: Double,
        oscillatorAmplitude: Double,
        phiRefHr: Double = 0.97,
        pdlmoOffsetHr: Double = 7.0
    ) {
        self.bioDate = bioDate
        self.x = x
        self.xc = xc
        self.n = n
        self.cbtMinHr = cbtMinHr
        self.pdlmoHr = pdlmoHr
        self.oscillatorAmplitude = oscillatorAmplitude
        self.phiRefHr = phiRefHr
        self.pdlmoOffsetHr = pdlmoOffsetHr
    }
}

public struct LockedModelRegistry: Codable, Sendable, Equatable {
    public let schemaVersion: String
    public let seedCutoffBioDate: String
    public let hrMaxBpm: Double
    public let hrRestBpm: Double
    public let saturationKinkBpm: Double
    public let kronauerSeedState: KronauerSeedState
    public let lr2Strain3d: LogisticModelWeights
    public let lr5NewOnset3d: LogisticModelWeights
    public let lr5AlertThreshold: Double
    public let hybridRigidityThresholdMs: Double
    public let hybridPostReturnStressThreshold: Double
    public let nnHrPrebedIntercept: Double
    public let nnHrPrebedWeights: [String: Double]
    public let nnHrPrebedFallbacks: [String: Double]
    public let nnHrPrebedMaeBandBpm: Double
    public let nnHrResidualSdBpm: Double
    public let nnHrOnsetIntercept: Double
    public let nnHrOnsetWeights: [String: Double]
    public let nnHrOnsetMaeBandBpm: Double
    public let counterfactual8FeatWeights: [String: Double]
    public let freeDayMidpointRefHr: Double

    public static let defaultLocked = LockedModelRegistry(
        schemaVersion: "v9.0",
        seedCutoffBioDate: "2026-12-10",
        hrMaxBpm: 198.0,
        hrRestBpm: 54.0,
        saturationKinkBpm: 50.0,
        kronauerSeedState: KronauerSeedState(
            bioDate: "2026-12-10",
            x: 0.8666324591134087,
            xc: 0.4767767756928615,
            n: 0.5565812376928604,
            cbtMinHr: 31.563710732923614,
            pdlmoHr: 24.563710732923614,
            oscillatorAmplitude: 1.048125048184666
        ),
        lr2Strain3d: LogisticModelWeights(
            features: ["in_sleep_stress_mean", "hrv_zscore_28d"],
            imputeMedians: [18.536, 0.009261],
            scalerMeans: [19.220409, -0.072248],
            scalerSds: [5.070096, 1.158988],
            intercept: -1.090034,
            coefStd: [1.300091, 0.214568]
        ),
        lr5NewOnset3d: LogisticModelWeights(
            features: [
                "in_sleep_stress_mean",
                "hrv_zscore_28d",
                "hrv_rmssd_diff_7d",
                "hr_dip_slope_first_3h",
                "is_post_return_f",
            ],
            imputeMedians: [17.557143, 0.258463, 10.19648, -1.054164, 0.0],
            scalerMeans: [17.904907, 0.217148, 11.253739, -1.059036, 0.078853],
            scalerSds: [4.236595, 1.041542, 4.899328, 1.347018, 0.269509],
            intercept: -3.137014,
            coefStd: [0.099168, -0.240505, -1.427211, 0.116357, 0.238144]
        ),
        lr5AlertThreshold: 0.15,
        hybridRigidityThresholdMs: 7.2,
        hybridPostReturnStressThreshold: 18.0,
        nnHrPrebedIntercept: 13.26,
        nnHrPrebedWeights: [
            "prev_nn_hr": 0.412,
            "nn_hr_roll7": 0.305,
            "lag0_active_hr": 0.0094,
            "cycle_trimp_lag0": 0.0093,
            "is_post_return_f": 0.919,
        ],
        nnHrPrebedFallbacks: [
            "prev_nn_hr": 48.75,
            "nn_hr_roll7": 48.73,
            "lag0_active_hr": 0.0,
            "cycle_trimp_lag0": 0.0,
            "is_post_return_f": 0.0,
        ],
        nnHrPrebedMaeBandBpm: 2.33,
        nnHrResidualSdBpm: 2.64,
        nnHrOnsetIntercept: 15.21,
        nnHrOnsetWeights: [
            "prev_nn_hr": 0.308,
            "nn_hr_roll7": 0.255,
            "lag0_active_hr": 0.0082,
            "onset_stress_60m_mean": 0.182,
        ],
        nnHrOnsetMaeBandBpm: 2.16,
        counterfactual8FeatWeights: [
            "prev_nn_hr": 0.2901,
            "lag0_trimmed_active_hr": 0.00796,
            "nn_hr_roll7_prior": 0.26919,
            "cycle_trimp_lag0": 0.00282,
            "is_post_return_window_f": 0.52386,
            "onset_stress_60m_mean": 0.18484,
            "sleep_debt_3d_min": 0.00216,
            "has_morning_swim": -0.72337,
        ],
        freeDayMidpointRefHr: 29.925
    )

    public init(
        schemaVersion: String,
        seedCutoffBioDate: String,
        hrMaxBpm: Double,
        hrRestBpm: Double,
        saturationKinkBpm: Double,
        kronauerSeedState: KronauerSeedState,
        lr2Strain3d: LogisticModelWeights,
        lr5NewOnset3d: LogisticModelWeights,
        lr5AlertThreshold: Double,
        hybridRigidityThresholdMs: Double,
        hybridPostReturnStressThreshold: Double,
        nnHrPrebedIntercept: Double,
        nnHrPrebedWeights: [String: Double],
        nnHrPrebedFallbacks: [String: Double],
        nnHrPrebedMaeBandBpm: Double,
        nnHrResidualSdBpm: Double,
        nnHrOnsetIntercept: Double,
        nnHrOnsetWeights: [String: Double],
        nnHrOnsetMaeBandBpm: Double,
        counterfactual8FeatWeights: [String: Double],
        freeDayMidpointRefHr: Double
    ) {
        self.schemaVersion = schemaVersion
        self.seedCutoffBioDate = seedCutoffBioDate
        self.hrMaxBpm = hrMaxBpm
        self.hrRestBpm = hrRestBpm
        self.saturationKinkBpm = saturationKinkBpm
        self.kronauerSeedState = kronauerSeedState
        self.lr2Strain3d = lr2Strain3d
        self.lr5NewOnset3d = lr5NewOnset3d
        self.lr5AlertThreshold = lr5AlertThreshold
        self.hybridRigidityThresholdMs = hybridRigidityThresholdMs
        self.hybridPostReturnStressThreshold = hybridPostReturnStressThreshold
        self.nnHrPrebedIntercept = nnHrPrebedIntercept
        self.nnHrPrebedWeights = nnHrPrebedWeights
        self.nnHrPrebedFallbacks = nnHrPrebedFallbacks
        self.nnHrPrebedMaeBandBpm = nnHrPrebedMaeBandBpm
        self.nnHrResidualSdBpm = nnHrResidualSdBpm
        self.nnHrOnsetIntercept = nnHrOnsetIntercept
        self.nnHrOnsetWeights = nnHrOnsetWeights
        self.nnHrOnsetMaeBandBpm = nnHrOnsetMaeBandBpm
        self.counterfactual8FeatWeights = counterfactual8FeatWeights
        self.freeDayMidpointRefHr = freeDayMidpointRefHr
    }
}

// MARK: - Equilibrium Field & Causal Graph View Snapshots (Sendable)

public struct EquilibriumVector: Codable, Sendable, Equatable {
    public let bioDate: String
    /// Normalized radius: <0.72 calm, 0.72..0.88 watch, 0.88..0.97 wall hug, 0.97..1.03 perimeter, 1.08..1.22 breach
    public let radius: Double
    /// Radians (0 = 12 o'clock BED STRESS, pi/2 = 3 o'clock HRV LOCK, pi = 6 o'clock 3H COOLING, 3pi/2 = 9 o'clock TRAVEL/LOAD)
    public let angleRadians: Double
    public let zone: EquilibriumZone
    public let dominantDriver: String
    public let bedStressPull: Double
    public let hrvLockPull: Double
    public let coolingPull: Double
    public let travelLoadPull: Double
    public let lr2StrainProb: Double?
    public let lr5OnsetProb: Double?
    public let hybridAlertActive: Bool

    public init(
        bioDate: String,
        radius: Double,
        angleRadians: Double,
        zone: EquilibriumZone,
        dominantDriver: String,
        bedStressPull: Double,
        hrvLockPull: Double,
        coolingPull: Double,
        travelLoadPull: Double,
        lr2StrainProb: Double?,
        lr5OnsetProb: Double?,
        hybridAlertActive: Bool
    ) {
        self.bioDate = bioDate
        self.radius = radius
        self.angleRadians = angleRadians
        self.zone = zone
        self.dominantDriver = dominantDriver
        self.bedStressPull = bedStressPull
        self.hrvLockPull = hrvLockPull
        self.coolingPull = coolingPull
        self.travelLoadPull = travelLoadPull
        self.lr2StrainProb = lr2StrainProb
        self.lr5OnsetProb = lr5OnsetProb
        self.hybridAlertActive = hybridAlertActive
    }
}

public struct DailyStateSnapshot: Codable, Sendable, Equatable {
    public let bioDate: String
    public let hasMainSleep: Bool
    public let mainStartUtcEpoch: Int64?
    public let mainEndUtcEpoch: Int64?
    public let tzOffsetMin: Int?
    public let asleepMin: Double?
    public let deepMin: Double?
    public let lightMin: Double?
    public let remMin: Double?
    public let awakeMin: Double?
    public let lateC3C5RemMin: Double?
    public let nnHrBpm: Double?
    public let isBelow50Floor: Bool
    public let hrvMeanMs: Double?
    public let hrvZscore28d: Double?
    public let hrvRmssdDiff7d: Double?
    public let hrDipSlopeFirst3h: Double?
    public let hrHrvAntiphaseR: Double?
    public let lemursNadirBinPct: Double?
    public let onsetStress60mMean: Double?
    public let inSleepStressMean: Double?
    public let markovEntropyRate: Double?
    public let sleepDebt3dMin: Double?
    public let pdlmoHr: Double?
    public let absMistimingHr: Double?
    public let isTravelAway: Bool
    public let isPostReturnWindow: Bool
    public let daysSinceReturn: Int?
    public let isStrainTrough: Bool
    public let hasNap: Bool
    public let napTotalMin: Double?
    public let cycleTrimpLag0: Double
    public let cycleTrimp72hMax: Double
    public let lastHighTrimpCycleEndUtc: Int64?
    public let tonightFloorForecastBpm: Double?
    public let tonightFloorBandBpm: Double
    public let equilibrium: EquilibriumVector
    public let verdictLine: String
    public let seesawVerdictLine: String

    public init(
        bioDate: String,
        hasMainSleep: Bool,
        mainStartUtcEpoch: Int64?,
        mainEndUtcEpoch: Int64?,
        tzOffsetMin: Int?,
        asleepMin: Double?,
        deepMin: Double?,
        lightMin: Double?,
        remMin: Double?,
        awakeMin: Double?,
        lateC3C5RemMin: Double?,
        nnHrBpm: Double?,
        isBelow50Floor: Bool,
        hrvMeanMs: Double?,
        hrvZscore28d: Double?,
        hrvRmssdDiff7d: Double?,
        hrDipSlopeFirst3h: Double?,
        hrHrvAntiphaseR: Double?,
        lemursNadirBinPct: Double?,
        onsetStress60mMean: Double?,
        inSleepStressMean: Double?,
        markovEntropyRate: Double?,
        sleepDebt3dMin: Double?,
        pdlmoHr: Double?,
        absMistimingHr: Double?,
        isTravelAway: Bool,
        isPostReturnWindow: Bool,
        daysSinceReturn: Int?,
        isStrainTrough: Bool,
        hasNap: Bool,
        napTotalMin: Double?,
        cycleTrimpLag0: Double,
        cycleTrimp72hMax: Double,
        lastHighTrimpCycleEndUtc: Int64?,
        tonightFloorForecastBpm: Double?,
        tonightFloorBandBpm: Double,
        equilibrium: EquilibriumVector,
        verdictLine: String,
        seesawVerdictLine: String
    ) {
        self.bioDate = bioDate
        self.hasMainSleep = hasMainSleep
        self.mainStartUtcEpoch = mainStartUtcEpoch
        self.mainEndUtcEpoch = mainEndUtcEpoch
        self.tzOffsetMin = tzOffsetMin
        self.asleepMin = asleepMin
        self.deepMin = deepMin
        self.lightMin = lightMin
        self.remMin = remMin
        self.awakeMin = awakeMin
        self.lateC3C5RemMin = lateC3C5RemMin
        self.nnHrBpm = nnHrBpm
        self.isBelow50Floor = isBelow50Floor
        self.hrvMeanMs = hrvMeanMs
        self.hrvZscore28d = hrvZscore28d
        self.hrvRmssdDiff7d = hrvRmssdDiff7d
        self.hrDipSlopeFirst3h = hrDipSlopeFirst3h
        self.hrHrvAntiphaseR = hrHrvAntiphaseR
        self.lemursNadirBinPct = lemursNadirBinPct
        self.onsetStress60mMean = onsetStress60mMean
        self.inSleepStressMean = inSleepStressMean
        self.markovEntropyRate = markovEntropyRate
        self.sleepDebt3dMin = sleepDebt3dMin
        self.pdlmoHr = pdlmoHr
        self.absMistimingHr = absMistimingHr
        self.isTravelAway = isTravelAway
        self.isPostReturnWindow = isPostReturnWindow
        self.daysSinceReturn = daysSinceReturn
        self.isStrainTrough = isStrainTrough
        self.hasNap = hasNap
        self.napTotalMin = napTotalMin
        self.cycleTrimpLag0 = cycleTrimpLag0
        self.cycleTrimp72hMax = cycleTrimp72hMax
        self.lastHighTrimpCycleEndUtc = lastHighTrimpCycleEndUtc
        self.tonightFloorForecastBpm = tonightFloorForecastBpm
        self.tonightFloorBandBpm = tonightFloorBandBpm
        self.equilibrium = equilibrium
        self.verdictLine = verdictLine
        self.seesawVerdictLine = seesawVerdictLine
    }
}

public struct CounterfactualRequest: Codable, Sendable, Equatable {
    public var onsetStress: Double
    public var cyclingTrimp: Double
    public var sleepDurationHr: Double
    public var morningBaySwim: Bool
    public var dimLights10PM: Bool
    public var protectWeekendWake: Bool
    public var basePrevNnHr: Double
    public var baseNnHrRoll7: Double
    public var baseLag0ActiveHr: Double
    public var baseOnsetStress: Double
    public var baseInSleepStress: Double
    public var baseHrvZscore28d: Double
    public var baseSleepDebt3dMin: Double
    public var baseSleepDurationHr: Double
    public var baseCyclingTrimp: Double
    public var isPostReturnWindow: Bool
    public var priorDayTrimp: Double

    public init(
        onsetStress: Double,
        cyclingTrimp: Double,
        sleepDurationHr: Double,
        morningBaySwim: Bool,
        dimLights10PM: Bool = false,
        protectWeekendWake: Bool = false,
        basePrevNnHr: Double = 48.75,
        baseNnHrRoll7: Double = 48.73,
        baseLag0ActiveHr: Double = 0.0,
        baseOnsetStress: Double = 30.0,
        baseInSleepStress: Double = 19.0,
        baseHrvZscore28d: Double = 0.0,
        baseSleepDebt3dMin: Double = 120.0,
        baseSleepDurationHr: Double = 6.5,
        baseCyclingTrimp: Double = 0.0,
        isPostReturnWindow: Bool = false,
        priorDayTrimp: Double = 0.0
    ) {
        self.onsetStress = onsetStress
        self.cyclingTrimp = cyclingTrimp
        self.sleepDurationHr = sleepDurationHr
        self.morningBaySwim = morningBaySwim
        self.dimLights10PM = dimLights10PM
        self.protectWeekendWake = protectWeekendWake
        self.basePrevNnHr = basePrevNnHr
        self.baseNnHrRoll7 = baseNnHrRoll7
        self.baseLag0ActiveHr = baseLag0ActiveHr
        self.baseOnsetStress = baseOnsetStress
        self.baseInSleepStress = baseInSleepStress
        self.baseHrvZscore28d = baseHrvZscore28d
        self.baseSleepDebt3dMin = baseSleepDebt3dMin
        self.baseSleepDurationHr = baseSleepDurationHr
        self.baseCyclingTrimp = baseCyclingTrimp
        self.isPostReturnWindow = isPostReturnWindow
        self.priorDayTrimp = priorDayTrimp
    }
}

public struct CounterfactualResponse: Codable, Sendable, Equatable {
    public let predictedNnHrBpm: Double
    public let deltaNnHrBpm: Double
    public let pBelow50Floor: Double
    public let deltaPBelow50Pp: Double
    public let pStrain3d: Double
    public let deltaPStrain3dPp: Double
    public let pPeakRested: Double
    public let projectedPdlmoShiftMin: Double
    /// Normalized cursor position 0.0 (deep equilibrium) .. 1.0 (crash) for `02 Web` ruler
    public let rulerPosition: Double
    public let guardrailWarnings: [String]

    public init(
        predictedNnHrBpm: Double,
        deltaNnHrBpm: Double,
        pBelow50Floor: Double,
        deltaPBelow50Pp: Double,
        pStrain3d: Double,
        deltaPStrain3dPp: Double,
        pPeakRested: Double,
        projectedPdlmoShiftMin: Double,
        rulerPosition: Double,
        guardrailWarnings: [String]
    ) {
        self.predictedNnHrBpm = predictedNnHrBpm
        self.deltaNnHrBpm = deltaNnHrBpm
        self.pBelow50Floor = pBelow50Floor
        self.deltaPBelow50Pp = deltaPBelow50Pp
        self.pStrain3d = pStrain3d
        self.deltaPStrain3dPp = deltaPStrain3dPp
        self.pPeakRested = pPeakRested
        self.projectedPdlmoShiftMin = projectedPdlmoShiftMin
        self.rulerPosition = rulerPosition
        self.guardrailWarnings = guardrailWarnings
    }
}
