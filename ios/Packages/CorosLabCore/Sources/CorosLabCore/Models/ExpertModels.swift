import Foundation
import os

// MARK: - Expert Domain & Brief Types (Section 5 Locked Contract)

public enum ExpertDomain: String, Codable, Sendable, CaseIterable {
    case sleep
    case running
    case swimming
    case cycling
    case athleteTwin = "athlete_twin"

    public func resolvedTitle(profile: PersonalProfileConfig = PersonalProfileStore.current) -> String {
        switch self {
        case .sleep: return "SLEEP EXPERT"
        case .running: return "RUNNING EXPERT"
        case .swimming: return "SWIMMING EXPERT"
        case .cycling: return "CYCLING EXPERT"
        case .athleteTwin: return profile.athleteExpertTitle
        }
    }
}

public struct ExpertDriverAttribution: Codable, Sendable, Equatable, Identifiable {
    public var id: String { feature }
    public let feature: String
    public let label: String
    public let impactScore: Double
    public let tone: LensAccentTone

    public init(
        feature: String,
        label: String,
        impactScore: Double,
        tone: LensAccentTone
    ) {
        self.feature = feature
        self.label = label
        self.impactScore = impactScore.isFinite ? impactScore : 0.0
        self.tone = tone
    }
}

public struct ExpertAnalysisBrief: Codable, Sendable, Equatable {
    public let expertId: ExpertDomain
    public let title: String                    // Resolved via PersonalProfileStore for athleteTwin!
    public let headline: String
    public let primaryScore: Double?            // 0..100 or probability/delta
    public let primaryScoreLabel: String?
    public let tone: LensAccentTone
    public let coachSummary: String
    public let topDrivers: [ExpertDriverAttribution]
    public let actionableMove: String
    public let usedOnlineAdaptation: Bool

    public init(
        expertId: ExpertDomain,
        title: String,
        headline: String,
        primaryScore: Double?,
        primaryScoreLabel: String?,
        tone: LensAccentTone,
        coachSummary: String,
        topDrivers: [ExpertDriverAttribution],
        actionableMove: String,
        usedOnlineAdaptation: Bool
    ) {
        self.expertId = expertId
        self.title = title
        self.headline = headline
        self.primaryScore = primaryScore.finiteOrNil
        self.primaryScoreLabel = primaryScoreLabel
        self.tone = tone
        self.coachSummary = coachSummary
        self.topDrivers = topDrivers
        self.actionableMove = actionableMove
        self.usedOnlineAdaptation = usedOnlineAdaptation
    }
}

// MARK: - Running Stop & Pause Microstructure Types (Section 2.5)

public enum StopKind: String, Codable, Sendable, CaseIterable {
    case briefTrafficStop = "brief_traffic_stop"
    case walkOrRecoveryBreak = "walk_or_recovery_break"
    case trackIntervalRest = "track_interval_rest"

    public var displayLabel: String {
        switch self {
        case .briefTrafficStop: return "Brief Stop (<=30s)"
        case .walkOrRecoveryBreak: return "Walk / Recovery Break (>30s)"
        case .trackIntervalRest: return "Track Interval Rest"
        }
    }
}

public enum StopFatiguePattern: String, Codable, Sendable, CaseIterable {
    case continuousClean = "continuous_clean"
    case tacticalTrafficOnly = "tactical_traffic_only"
    case neuromuscularReset = "neuromuscular_reset"
    case centralCardioFatigue = "central_cardio_fatigue"
    case peripheralMechanicalFade = "peripheral_mechanical_fade"
    case trackIntervalStructure = "track_interval_structure"

    public var displayLabel: String {
        switch self {
        case .continuousClean: return "CONTINUOUS · CLEAN"
        case .tacticalTrafficOnly: return "BRIEF TRAFFIC STOPS ONLY"
        case .neuromuscularReset: return "PRODUCTIVE FORM RESET"
        case .centralCardioFatigue: return "CARDIO CEILING BREAKS"
        case .peripheralMechanicalFade: return "LEG STIFFNESS FADE"
        case .trackIntervalStructure: return "TRACK INTERVAL RESTS"
        }
    }

    public var tone: LensAccentTone {
        switch self {
        case .continuousClean, .tacticalTrafficOnly, .trackIntervalStructure:
            return .mint
        case .neuromuscularReset:
            return .bayCyan
        case .centralCardioFatigue, .peripheralMechanicalFade:
            return .amber
        }
    }
}

public struct RunningStopEvent: Codable, Sendable, Equatable, Identifiable {
    public let id: Int
    public let startRelSec: Int
    public let durationSec: Double
    public let distanceMiAtStop: Double?
    public let kind: StopKind
    public let isWatchPause: Bool
    public let hrPreBpm: Double?
    public let hrMinDuringBpm: Double?
    public let hrr15Bpm: Double?
    public let hrr30Bpm: Double?
    public let preGctMs: Double?
    public let postGctMs: Double?
    public let preCadenceSpm: Double?
    public let postCadenceSpm: Double?
    public let preEf: Double?
    public let postEf: Double?

    public init(
        id: Int,
        startRelSec: Int,
        durationSec: Double,
        distanceMiAtStop: Double?,
        kind: StopKind,
        isWatchPause: Bool = false,
        hrPreBpm: Double?,
        hrMinDuringBpm: Double?,
        hrr15Bpm: Double?,
        hrr30Bpm: Double?,
        preGctMs: Double?,
        postGctMs: Double?,
        preCadenceSpm: Double?,
        postCadenceSpm: Double?,
        preEf: Double? = nil,
        postEf: Double? = nil
    ) {
        self.id = id
        self.startRelSec = startRelSec
        self.durationSec = durationSec.isFinite ? max(0.0, durationSec) : 0.0
        self.distanceMiAtStop = distanceMiAtStop.finiteOrNil
        self.kind = kind
        self.isWatchPause = isWatchPause
        self.hrPreBpm = hrPreBpm.finiteOrNil
        self.hrMinDuringBpm = hrMinDuringBpm.finiteOrNil
        self.hrr15Bpm = hrr15Bpm.finiteOrNil
        self.hrr30Bpm = hrr30Bpm.finiteOrNil
        self.preGctMs = preGctMs.finiteOrNil
        self.postGctMs = postGctMs.finiteOrNil
        self.preCadenceSpm = preCadenceSpm.finiteOrNil
        self.postCadenceSpm = postCadenceSpm.finiteOrNil
        self.preEf = preEf.finiteOrNil
        self.postEf = postEf.finiteOrNil
    }
}

public struct RunningStopMicrostructureResult: Codable, Sendable, Equatable {
    public let events: [RunningStopEvent]
    public let shortStopCount: Int
    public let longBreakCount: Int
    public let trackRestCount: Int
    public let totalStoppedSec: Double
    public let stoppedPctOfElapsed: Double
    public let firstStopElapsedMin: Double?
    public let firstStopDistanceMi: Double?
    public let meanHrr15Bpm: Double?
    public let meanHrr30Bpm: Double?
    public let meanPostStopGctDeltaMs: Double?
    public let meanPostStopCadenceDeltaSpm: Double?
    public let meanPostStopEfDeltaPct: Double?
    public let withinBoutEfDriftPct: Double?
    public let longestContinuousBoutMin: Double?
    public let longestContinuousBoutMi: Double?
    public let fatigueClassification: StopFatiguePattern
    public let coachTakeaway: String

    public init(
        events: [RunningStopEvent],
        shortStopCount: Int,
        longBreakCount: Int,
        trackRestCount: Int,
        totalStoppedSec: Double,
        stoppedPctOfElapsed: Double,
        firstStopElapsedMin: Double?,
        firstStopDistanceMi: Double?,
        meanHrr15Bpm: Double?,
        meanHrr30Bpm: Double?,
        meanPostStopGctDeltaMs: Double?,
        meanPostStopCadenceDeltaSpm: Double?,
        meanPostStopEfDeltaPct: Double?,
        withinBoutEfDriftPct: Double?,
        longestContinuousBoutMin: Double?,
        longestContinuousBoutMi: Double?,
        fatigueClassification: StopFatiguePattern,
        coachTakeaway: String
    ) {
        self.events = events
        self.shortStopCount = shortStopCount
        self.longBreakCount = longBreakCount
        self.trackRestCount = trackRestCount
        self.totalStoppedSec = totalStoppedSec.isFinite ? max(0.0, totalStoppedSec) : 0.0
        self.stoppedPctOfElapsed = stoppedPctOfElapsed.isFinite ? min(100.0, max(0.0, stoppedPctOfElapsed)) : 0.0
        self.firstStopElapsedMin = firstStopElapsedMin.finiteOrNil
        self.firstStopDistanceMi = firstStopDistanceMi.finiteOrNil
        self.meanHrr15Bpm = meanHrr15Bpm.finiteOrNil
        self.meanHrr30Bpm = meanHrr30Bpm.finiteOrNil
        self.meanPostStopGctDeltaMs = meanPostStopGctDeltaMs.finiteOrNil
        self.meanPostStopCadenceDeltaSpm = meanPostStopCadenceDeltaSpm.finiteOrNil
        self.meanPostStopEfDeltaPct = meanPostStopEfDeltaPct.finiteOrNil
        self.withinBoutEfDriftPct = withinBoutEfDriftPct.finiteOrNil
        self.longestContinuousBoutMin = longestContinuousBoutMin.finiteOrNil
        self.longestContinuousBoutMi = longestContinuousBoutMi.finiteOrNil
        self.fatigueClassification = fatigueClassification
        self.coachTakeaway = coachTakeaway
    }

    public var totalStopCount: Int { events.count }
}

// MARK: - Inter-Expert Conference & Report Models

public struct InterExpertConferenceBrief: Codable, Sendable, Equatable {
    public let leadExpertId: ExpertDomain
    public let leadExpertTitle: String
    public let participatingExperts: [ExpertDomain]
    public let arbitrationTier: Int // 1 = Sports Doctor Safety Veto ... 5 = Baseline Optimization
    public let consensusHeadline: String
    public let consensusSummary: String
    public let sleepExpertNote: String
    public let athleteTwinNote: String
    public let sportsDoctorNote: String?
    public let whatsImproving: String
    public let whatMattersMost: String
    public let nextSessionTarget: String
    public let tone: LensAccentTone

    public init(
        leadExpertId: ExpertDomain,
        leadExpertTitle: String,
        participatingExperts: [ExpertDomain],
        arbitrationTier: Int,
        consensusHeadline: String,
        consensusSummary: String,
        sleepExpertNote: String,
        athleteTwinNote: String,
        sportsDoctorNote: String?,
        whatsImproving: String,
        whatMattersMost: String,
        nextSessionTarget: String,
        tone: LensAccentTone
    ) {
        self.leadExpertId = leadExpertId
        self.leadExpertTitle = leadExpertTitle
        self.participatingExperts = participatingExperts
        self.arbitrationTier = arbitrationTier
        self.consensusHeadline = consensusHeadline
        self.consensusSummary = consensusSummary
        self.sleepExpertNote = sleepExpertNote
        self.athleteTwinNote = athleteTwinNote
        self.sportsDoctorNote = sportsDoctorNote
        self.whatsImproving = whatsImproving
        self.whatMattersMost = whatMattersMost
        self.nextSessionTarget = nextSessionTarget
        self.tone = tone
    }
}

public struct WorkoutExpertReport: Codable, Sendable, Equatable {
    public let workoutId: String
    public let leadExpert: ExpertAnalysisBrief
    public let sleepExpertBrief: ExpertAnalysisBrief
    public let athleteTwinBrief: ExpertAnalysisBrief
    public let conference: InterExpertConferenceBrief
    public let stopMicrostructure: RunningStopMicrostructureResult?
    public let sportsDoctorDiagnosis: SportsDoctorDiagnosis?
    public let whatsImproving: String
    public let whatMattersMost: String
    public let nextSessionTarget: String
    public let extractedFeatures: [String: Double]

    public init(
        workoutId: String,
        leadExpert: ExpertAnalysisBrief,
        sleepExpertBrief: ExpertAnalysisBrief,
        athleteTwinBrief: ExpertAnalysisBrief,
        conference: InterExpertConferenceBrief,
        stopMicrostructure: RunningStopMicrostructureResult?,
        sportsDoctorDiagnosis: SportsDoctorDiagnosis?,
        whatsImproving: String,
        whatMattersMost: String,
        nextSessionTarget: String,
        extractedFeatures: [String: Double]
    ) {
        self.workoutId = workoutId
        self.leadExpert = leadExpert
        self.sleepExpertBrief = sleepExpertBrief
        self.athleteTwinBrief = athleteTwinBrief
        self.conference = conference
        self.stopMicrostructure = stopMicrostructure
        self.sportsDoctorDiagnosis = sportsDoctorDiagnosis
        self.whatsImproving = whatsImproving
        self.whatMattersMost = whatMattersMost
        self.nextSessionTarget = nextSessionTarget
        self.extractedFeatures = extractedFeatures
    }
}

public struct SleepExpertReport: Codable, Sendable, Equatable {
    public let bioDate: String
    public let sleepExpert: ExpertAnalysisBrief
    public let athleteTwin: ExpertAnalysisBrief
    public let conference: InterExpertConferenceBrief
    public let predictedTonightFloorBpm: Double?
    public let crash3dProb: Double?
    public let sleepQualityScore: Double?
    public let holisticReadinessScore: Double?
    public let overreaching7dProb: Double?
    public let sorenessEscalationProb: Double?
    public let recentSoreRegionsSummary: String?
    public let whatsImproving: String
    public let whatMattersMost: String
    public let tonightTarget: String

    public init(
        bioDate: String,
        sleepExpert: ExpertAnalysisBrief,
        athleteTwin: ExpertAnalysisBrief,
        conference: InterExpertConferenceBrief,
        predictedTonightFloorBpm: Double?,
        crash3dProb: Double?,
        sleepQualityScore: Double?,
        holisticReadinessScore: Double?,
        overreaching7dProb: Double?,
        sorenessEscalationProb: Double?,
        recentSoreRegionsSummary: String?,
        whatsImproving: String,
        whatMattersMost: String,
        tonightTarget: String
    ) {
        self.bioDate = bioDate
        self.sleepExpert = sleepExpert
        self.athleteTwin = athleteTwin
        self.conference = conference
        self.predictedTonightFloorBpm = predictedTonightFloorBpm.finiteOrNil
        self.crash3dProb = crash3dProb.finiteOrNil
        self.sleepQualityScore = sleepQualityScore.finiteOrNil
        self.holisticReadinessScore = holisticReadinessScore.finiteOrNil
        self.overreaching7dProb = overreaching7dProb.finiteOrNil
        self.sorenessEscalationProb = sorenessEscalationProb.finiteOrNil
        self.recentSoreRegionsSummary = recentSoreRegionsSummary
        self.whatsImproving = whatsImproving
        self.whatMattersMost = whatMattersMost
        self.tonightTarget = tonightTarget
    }
}

// MARK: - On-Device Continual Learning Persistence Models

public struct ExpertOnlineStateRecord: Codable, Sendable, Equatable, Identifiable {
    public var id: String { expertId }
    public let expertId: String
    public let stateJson: String
    public let sampleCount: Int
    public let lastTargetDate: String?
    public let updatedAtEpoch: Int64

    public init(
        expertId: String,
        stateJson: String,
        sampleCount: Int,
        lastTargetDate: String?,
        updatedAtEpoch: Int64
    ) {
        self.expertId = expertId
        self.stateJson = stateJson
        self.sampleCount = sampleCount
        self.lastTargetDate = lastTargetDate
        self.updatedAtEpoch = updatedAtEpoch
    }
}

public struct RLSHeadOnlineState: Codable, Sendable, Equatable {
    public var headId: String
    public var weights: [Double]
    public var pMatrix: [Double]
    public var nUpdates: Int
    public var ewmaResidualSq: Double
    public var recentAbsResiduals: [Double]
    public var aciAlpha: Double

    public init(
        headId: String,
        weights: [Double],
        pMatrix: [Double],
        nUpdates: Int = 0,
        ewmaResidualSq: Double = 0.0,
        recentAbsResiduals: [Double] = [],
        aciAlpha: Double = 0.15
    ) {
        self.headId = headId
        self.weights = weights
        self.pMatrix = pMatrix
        self.nUpdates = nUpdates
        self.ewmaResidualSq = ewmaResidualSq
        self.recentAbsResiduals = recentAbsResiduals
        self.aciAlpha = aciAlpha
    }

    public static func initial(headId: String, dimension: Int, initialPDiag: Double) -> RLSHeadOnlineState {
        let d = max(1, dimension)
        let diag = min(2.0, max(1e-4, initialPDiag.isFinite ? initialPDiag : 0.15))
        var p = [Double](repeating: 0.0, count: d * d)
        for i in 0..<d {
            p[i * d + i] = diag
        }
        return RLSHeadOnlineState(
            headId: headId,
            weights: [Double](repeating: 0.0, count: d),
            pMatrix: p,
            nUpdates: 0,
            ewmaResidualSq: 0.0,
            recentAbsResiduals: [],
            aciAlpha: 0.15
        )
    }
}

public struct EWMAMetricOnlineState: Codable, Sendable, Equatable {
    public var mean: Double
    public var variance: Double
    public var n: Int

    public init(mean: Double, variance: Double, n: Int) {
        self.mean = mean.isFinite ? mean : 0.0
        self.variance = variance.isFinite ? max(0.0, variance) : 1.0
        self.n = max(0, n)
    }

    public var std: Double {
        sqrt(max(variance, 1e-6))
    }
}

public struct BayesianSorenessPrior: Codable, Sendable, Equatable {
    public var alphaSore: Double
    public var betaClear: Double
    public var alphaSharp: Double
    public var betaNonSharp: Double
    public var recentEventEpochs: [Int64]

    public init(
        alphaSore: Double = 1.0,
        betaClear: Double = 4.0,
        alphaSharp: Double = 0.5,
        betaNonSharp: Double = 4.5,
        recentEventEpochs: [Int64] = []
    ) {
        self.alphaSore = alphaSore.isFinite ? max(0.1, alphaSore) : 1.0
        self.betaClear = betaClear.isFinite ? max(0.1, betaClear) : 4.0
        self.alphaSharp = alphaSharp.isFinite ? max(0.1, alphaSharp) : 0.5
        self.betaNonSharp = betaNonSharp.isFinite ? max(0.1, betaNonSharp) : 4.5
        self.recentEventEpochs = recentEventEpochs
    }

    public var posteriorSorenessProb: Double {
        alphaSore / max(alphaSore + betaClear, 1e-6)
    }

    public var posteriorSharpProb: Double {
        alphaSharp / max(alphaSharp + betaNonSharp, 1e-6)
    }

    public func eventsWithin(days: Int, of referenceEpoch: Int64) -> Int {
        let cutoff = referenceEpoch - Int64(days) * 86_400
        return recentEventEpochs.filter { $0 >= cutoff && $0 <= referenceEpoch }.count
    }
}

public struct ExpertOnlineStatePayload: Codable, Sendable, Equatable {
    public var schemaVersion: String
    public var expertId: String
    public var rlsHeads: [String: RLSHeadOnlineState]
    public var ewmaMetrics: [String: EWMAMetricOnlineState]
    public var sorenessPriors: [String: BayesianSorenessPrior]
    public var processedObservationIds: [String]
    public var lastTargetDate: String?
    public var sampleCount: Int
    public var updatedAtEpoch: Int64

    public init(
        schemaVersion: String = "v10.0",
        expertId: String,
        rlsHeads: [String: RLSHeadOnlineState] = [:],
        ewmaMetrics: [String: EWMAMetricOnlineState] = [:],
        sorenessPriors: [String: BayesianSorenessPrior] = [:],
        processedObservationIds: [String] = [],
        lastTargetDate: String? = nil,
        sampleCount: Int = 0,
        updatedAtEpoch: Int64 = 0
    ) {
        self.schemaVersion = schemaVersion
        self.expertId = expertId
        self.rlsHeads = rlsHeads
        self.ewmaMetrics = ewmaMetrics
        self.sorenessPriors = sorenessPriors
        self.processedObservationIds = processedObservationIds
        self.lastTargetDate = lastTargetDate
        self.sampleCount = sampleCount
        self.updatedAtEpoch = updatedAtEpoch
    }

    public mutating func markObservationProcessed(_ observationId: String, maxTracked: Int = 128) {
        if !processedObservationIds.contains(observationId) {
            processedObservationIds.append(observationId)
            if processedObservationIds.count > maxTracked {
                processedObservationIds.removeFirst(processedObservationIds.count - maxTracked)
            }
        }
    }
}

// MARK: - ML Artifact Bundle Schema (`experts_weights.*.json`, Section 2)

public struct FeatureNormSpec: Codable, Sendable, Equatable {
    public let name: String
    public let imputeValue: Double
    public let mean: Double
    public let std: Double
    public let clipMin: Double
    public let clipMax: Double
    public let rawMin: Double?
    public let rawMax: Double?

    enum CodingKeys: String, CodingKey {
        case name
        case imputeValue = "impute_value"
        case mean
        case std
        case clipMin = "clip_min"
        case clipMax = "clip_max"
        case rawMin = "raw_min"
        case rawMax = "raw_max"
    }

    public init(
        name: String,
        imputeValue: Double,
        mean: Double,
        std: Double,
        clipMin: Double = -4.0,
        clipMax: Double = 4.0,
        rawMin: Double? = nil,
        rawMax: Double? = nil
    ) {
        self.name = name
        self.imputeValue = imputeValue
        self.mean = mean
        self.std = std
        self.clipMin = clipMin
        self.clipMax = clipMax
        self.rawMin = rawMin
        self.rawMax = rawMax
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.name = try c.decode(String.self, forKey: .name)
        self.imputeValue = try c.decodeIfPresent(Double.self, forKey: .imputeValue) ?? 0.0
        self.mean = try c.decodeIfPresent(Double.self, forKey: .mean) ?? 0.0
        self.std = try c.decodeIfPresent(Double.self, forKey: .std) ?? 1.0
        self.clipMin = try c.decodeIfPresent(Double.self, forKey: .clipMin) ?? -4.0
        self.clipMax = try c.decodeIfPresent(Double.self, forKey: .clipMax) ?? 4.0
        self.rawMin = try c.decodeIfPresent(Double.self, forKey: .rawMin)
        self.rawMax = try c.decodeIfPresent(Double.self, forKey: .rawMax)
    }
}

public struct LinearModelSpec: Codable, Sendable, Equatable {
    public let intercept: Double
    public let weights: [Double]
    public let temperature: Double

    public init(intercept: Double, weights: [Double], temperature: Double = 1.0) {
        self.intercept = intercept
        self.weights = weights
        self.temperature = temperature
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.intercept = try c.decode(Double.self, forKey: .intercept)
        self.weights = try c.decode([Double].self, forKey: .weights)
        self.temperature = try c.decodeIfPresent(Double.self, forKey: .temperature) ?? 1.0
    }
}

public struct LayerNormSpec: Codable, Sendable, Equatable {
    public let gamma: [Double]
    public let beta: [Double]
    public let eps: Double

    public init(gamma: [Double], beta: [Double], eps: Double = 1e-5) {
        self.gamma = gamma
        self.beta = beta
        self.eps = eps
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.gamma = try c.decode([Double].self, forKey: .gamma)
        self.beta = try c.decode([Double].self, forKey: .beta)
        self.eps = try c.decodeIfPresent(Double.self, forKey: .eps) ?? 1e-5
    }
}

public struct MLPLayerSpec: Codable, Sendable, Equatable {
    public let inDim: Int
    public let outDim: Int
    public let weights: [[Double]]
    public let biases: [Double]
    public let activation: String
    public let layerNorm: LayerNormSpec?
    public let residualSkip: Bool

    enum CodingKeys: String, CodingKey {
        case inDim = "in_dim"
        case outDim = "out_dim"
        case weights
        case biases
        case activation
        case layerNorm = "layer_norm"
        case residualSkip = "residual_skip"
    }

    public init(
        inDim: Int,
        outDim: Int,
        weights: [[Double]],
        biases: [Double],
        activation: String,
        layerNorm: LayerNormSpec? = nil,
        residualSkip: Bool = false
    ) {
        self.inDim = inDim
        self.outDim = outDim
        self.weights = weights
        self.biases = biases
        self.activation = activation
        self.layerNorm = layerNorm
        self.residualSkip = residualSkip
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.inDim = try c.decode(Int.self, forKey: .inDim)
        self.outDim = try c.decode(Int.self, forKey: .outDim)
        self.weights = try c.decode([[Double]].self, forKey: .weights)
        self.biases = try c.decode([Double].self, forKey: .biases)
        self.activation = try c.decodeIfPresent(String.self, forKey: .activation) ?? "linear"
        self.layerNorm = try c.decodeIfPresent(LayerNormSpec.self, forKey: .layerNorm)
        self.residualSkip = try c.decodeIfPresent(Bool.self, forKey: .residualSkip) ?? false
    }
}

public struct MLPModelSpec: Codable, Sendable, Equatable {
    public let layers: [MLPLayerSpec]

    public init(layers: [MLPLayerSpec]) {
        self.layers = layers
    }
}

public struct EnsembleBlendSpec: Codable, Sendable, Equatable {
    public let mlpWeight: Double
    public let linearWeight: Double
    public let onlineRlsWeight: Double

    enum CodingKeys: String, CodingKey {
        case mlpWeight = "mlp_weight"
        case linearWeight = "linear_weight"
        case onlineRlsWeight = "online_rls_weight"
    }

    public init(mlpWeight: Double, linearWeight: Double, onlineRlsWeight: Double = 0.30) {
        self.mlpWeight = mlpWeight
        self.linearWeight = linearWeight
        self.onlineRlsWeight = onlineRlsWeight
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.mlpWeight = try c.decodeIfPresent(Double.self, forKey: .mlpWeight) ?? 0.0
        self.linearWeight = try c.decodeIfPresent(Double.self, forKey: .linearWeight) ?? 1.0
        self.onlineRlsWeight = try c.decodeIfPresent(Double.self, forKey: .onlineRlsWeight) ?? 0.30
    }
}

public struct FeatureImportanceSpec: Codable, Sendable, Equatable {
    public let feature: String
    public let importance: Double
    public let directionSign: Double
    public let highLabel: String
    public let lowLabel: String

    enum CodingKeys: String, CodingKey {
        case feature
        case importance
        case directionSign = "direction_sign"
        case highLabel = "high_label"
        case lowLabel = "low_label"
    }

    public init(
        feature: String,
        importance: Double,
        directionSign: Double,
        highLabel: String,
        lowLabel: String
    ) {
        self.feature = feature
        self.importance = importance
        self.directionSign = directionSign
        self.highLabel = highLabel
        self.lowLabel = lowLabel
    }
}

public struct OnlineLearningConfig: Codable, Sendable, Equatable {
    public let enabled: Bool
    public let algorithm: String
    public let compactFeatureIndices: [Int]
    public let forgettingFactor: Double
    public let initialPDiag: Double
    public let maxWeightDriftL2: Double
    public let residualClip: Double
    public let maxOnlineBlend: Double
    public let rampSamples: Int
    public let ewmaAlpha: Double
    public let priorAlpha: Double?
    public let priorBeta: Double?

    enum CodingKeys: String, CodingKey {
        case enabled
        case algorithm
        case compactFeatureIndices = "compact_feature_indices"
        case forgettingFactor = "forgetting_factor"
        case initialPDiag = "initial_p_diag"
        case maxWeightDriftL2 = "max_weight_drift_l2"
        case residualClip = "residual_clip"
        case maxOnlineBlend = "max_online_blend"
        case rampSamples = "ramp_samples"
        case ewmaAlpha = "ewma_alpha"
        case priorAlpha = "prior_alpha"
        case priorBeta = "prior_beta"
    }

    public init(
        enabled: Bool = true,
        algorithm: String = "rls",
        compactFeatureIndices: [Int] = [],
        forgettingFactor: Double = 0.985,
        initialPDiag: Double = 0.15,
        maxWeightDriftL2: Double = 1.5,
        residualClip: Double = 6.0,
        maxOnlineBlend: Double = 0.30,
        rampSamples: Int = 14,
        ewmaAlpha: Double = 0.08,
        priorAlpha: Double? = nil,
        priorBeta: Double? = nil
    ) {
        self.enabled = enabled
        self.algorithm = algorithm
        self.compactFeatureIndices = compactFeatureIndices
        self.forgettingFactor = forgettingFactor
        self.initialPDiag = initialPDiag
        self.maxWeightDriftL2 = maxWeightDriftL2
        self.residualClip = residualClip
        self.maxOnlineBlend = maxOnlineBlend
        self.rampSamples = rampSamples
        self.ewmaAlpha = ewmaAlpha
        self.priorAlpha = priorAlpha
        self.priorBeta = priorBeta
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        self.algorithm = try c.decodeIfPresent(String.self, forKey: .algorithm) ?? "rls"
        self.compactFeatureIndices = try c.decodeIfPresent([Int].self, forKey: .compactFeatureIndices) ?? []
        self.forgettingFactor = try c.decodeIfPresent(Double.self, forKey: .forgettingFactor) ?? 0.985
        self.initialPDiag = try c.decodeIfPresent(Double.self, forKey: .initialPDiag) ?? 0.15
        self.maxWeightDriftL2 = try c.decodeIfPresent(Double.self, forKey: .maxWeightDriftL2) ?? 1.5
        self.residualClip = try c.decodeIfPresent(Double.self, forKey: .residualClip) ?? 6.0
        self.maxOnlineBlend = try c.decodeIfPresent(Double.self, forKey: .maxOnlineBlend) ?? 0.30
        self.rampSamples = try c.decodeIfPresent(Int.self, forKey: .rampSamples) ?? 14
        self.ewmaAlpha = try c.decodeIfPresent(Double.self, forKey: .ewmaAlpha) ?? 0.08
        self.priorAlpha = try c.decodeIfPresent(Double.self, forKey: .priorAlpha)
        self.priorBeta = try c.decodeIfPresent(Double.self, forKey: .priorBeta)
    }
}

public struct ReferenceDistributionSpec: Codable, Sendable, Equatable {
    public let p10: Double
    public let p25: Double
    public let p50: Double
    public let p75: Double
    public let p90: Double
    public let mean: Double
    public let std: Double
    public let n: Int
    public let ewmaAlpha: Double

    enum CodingKeys: String, CodingKey {
        case p10, p25, p50, p75, p90, mean, std, n
        case ewmaAlpha = "ewma_alpha"
    }

    public init(
        p10: Double,
        p25: Double,
        p50: Double,
        p75: Double,
        p90: Double,
        mean: Double,
        std: Double,
        n: Int,
        ewmaAlpha: Double = 0.06
    ) {
        self.p10 = p10
        self.p25 = p25
        self.p50 = p50
        self.p75 = p75
        self.p90 = p90
        self.mean = mean
        self.std = std
        self.n = n
        self.ewmaAlpha = ewmaAlpha
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.p10 = try c.decodeIfPresent(Double.self, forKey: .p10) ?? 0.0
        self.p25 = try c.decodeIfPresent(Double.self, forKey: .p25) ?? 0.0
        self.p50 = try c.decodeIfPresent(Double.self, forKey: .p50) ?? 0.0
        self.p75 = try c.decodeIfPresent(Double.self, forKey: .p75) ?? 0.0
        self.p90 = try c.decodeIfPresent(Double.self, forKey: .p90) ?? 0.0
        self.mean = try c.decodeIfPresent(Double.self, forKey: .mean) ?? self.p50
        self.std = try c.decodeIfPresent(Double.self, forKey: .std) ?? 1.0
        self.n = try c.decodeIfPresent(Int.self, forKey: .n) ?? 0
        self.ewmaAlpha = try c.decodeIfPresent(Double.self, forKey: .ewmaAlpha) ?? 0.06
    }
}

public struct ExpertHeadArtifact: Codable, Sendable, Equatable, Identifiable {
    public var id: String { headId }
    public let headId: String
    public let taskType: String // "regression" | "binary_classification"
    public let targetUnit: String?
    public let outputClip: [Double]?
    public let features: [FeatureNormSpec]
    public let linearModel: LinearModelSpec?
    public let mlpModel: MLPModelSpec?
    public let ensembleBlend: EnsembleBlendSpec
    public let featureImportance: [FeatureImportanceSpec]
    public let onlineLearning: OnlineLearningConfig?

    enum CodingKeys: String, CodingKey {
        case headId = "head_id"
        case taskType = "task_type"
        case targetUnit = "target_unit"
        case outputClip = "output_clip"
        case features
        case linearModel = "linear_model"
        case mlpModel = "mlp_model"
        case ensembleBlend = "ensemble_blend"
        case featureImportance = "feature_importance"
        case onlineLearning = "online_learning"
    }

    public init(
        headId: String,
        taskType: String,
        targetUnit: String? = nil,
        outputClip: [Double]? = nil,
        features: [FeatureNormSpec],
        linearModel: LinearModelSpec? = nil,
        mlpModel: MLPModelSpec? = nil,
        ensembleBlend: EnsembleBlendSpec = EnsembleBlendSpec(mlpWeight: 0.0, linearWeight: 1.0, onlineRlsWeight: 0.30),
        featureImportance: [FeatureImportanceSpec] = [],
        onlineLearning: OnlineLearningConfig? = nil
    ) {
        self.headId = headId
        self.taskType = taskType
        self.targetUnit = targetUnit
        self.outputClip = outputClip
        self.features = features
        self.linearModel = linearModel
        self.mlpModel = mlpModel
        self.ensembleBlend = ensembleBlend
        self.featureImportance = featureImportance
        self.onlineLearning = onlineLearning
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.headId = try c.decode(String.self, forKey: .headId)
        self.taskType = try c.decode(String.self, forKey: .taskType)
        self.targetUnit = try c.decodeIfPresent(String.self, forKey: .targetUnit)
        self.outputClip = try c.decodeIfPresent([Double].self, forKey: .outputClip)
        self.features = try c.decodeIfPresent([FeatureNormSpec].self, forKey: .features) ?? []
        self.linearModel = try c.decodeIfPresent(LinearModelSpec.self, forKey: .linearModel)
        self.mlpModel = try c.decodeIfPresent(MLPModelSpec.self, forKey: .mlpModel)
        self.ensembleBlend = try c.decodeIfPresent(EnsembleBlendSpec.self, forKey: .ensembleBlend)
            ?? EnsembleBlendSpec(mlpWeight: 0.0, linearWeight: 1.0, onlineRlsWeight: 0.30)
        self.featureImportance = try c.decodeIfPresent([FeatureImportanceSpec].self, forKey: .featureImportance) ?? []
        self.onlineLearning = try c.decodeIfPresent(OnlineLearningConfig.self, forKey: .onlineLearning)
    }
}

public struct ExpertValidationMetrics: Codable, Sendable, Equatable {
    public let oofMae: Double?
    public let oofRmse: Double?
    public let oofR2: Double?
    public let oofAuroc: Double?
    public let oofBrier: Double?
    public let calibrationEce: Double?

    enum CodingKeys: String, CodingKey {
        case oofMae = "oof_mae"
        case oofRmse = "oof_rmse"
        case oofR2 = "oof_r2"
        case oofAuroc = "oof_auroc"
        case oofBrier = "oof_brier"
        case calibrationEce = "calibration_ece"
    }

    public init(
        oofMae: Double? = nil,
        oofRmse: Double? = nil,
        oofR2: Double? = nil,
        oofAuroc: Double? = nil,
        oofBrier: Double? = nil,
        calibrationEce: Double? = nil
    ) {
        self.oofMae = oofMae.finiteOrNil
        self.oofRmse = oofRmse.finiteOrNil
        self.oofR2 = oofR2.finiteOrNil
        self.oofAuroc = oofAuroc.finiteOrNil
        self.oofBrier = oofBrier.finiteOrNil
        self.calibrationEce = calibrationEce.finiteOrNil
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.oofMae = (try? c.decodeIfPresent(Double.self, forKey: .oofMae)).finiteOrNil
        self.oofRmse = (try? c.decodeIfPresent(Double.self, forKey: .oofRmse)).finiteOrNil
        self.oofR2 = (try? c.decodeIfPresent(Double.self, forKey: .oofR2)).finiteOrNil
        self.oofAuroc = (try? c.decodeIfPresent(Double.self, forKey: .oofAuroc)).finiteOrNil
        self.oofBrier = (try? c.decodeIfPresent(Double.self, forKey: .oofBrier)).finiteOrNil
        self.calibrationEce = (try? c.decodeIfPresent(Double.self, forKey: .calibrationEce)).finiteOrNil
    }
}

public struct ExpertModelArtifact: Codable, Sendable, Equatable, Identifiable {
    public var id: String { expertId }
    public let expertId: String
    public let modelVersion: String
    public let trainingSampleCount: Int
    public let validationMetrics: ExpertValidationMetrics
    public let heads: [ExpertHeadArtifact]
    public let referenceDistributions: [String: ReferenceDistributionSpec]

    enum CodingKeys: String, CodingKey {
        case expertId = "expert_id"
        case modelVersion = "model_version"
        case trainingSampleCount = "training_sample_count"
        case validationMetrics = "validation_metrics"
        case heads
        case referenceDistributions = "reference_distributions"
    }

    public init(
        expertId: String,
        modelVersion: String = "v10.0",
        trainingSampleCount: Int = 0,
        validationMetrics: ExpertValidationMetrics = ExpertValidationMetrics(),
        heads: [ExpertHeadArtifact],
        referenceDistributions: [String: ReferenceDistributionSpec] = [:]
    ) {
        self.expertId = expertId
        self.modelVersion = modelVersion
        self.trainingSampleCount = trainingSampleCount
        self.validationMetrics = validationMetrics
        self.heads = heads
        self.referenceDistributions = referenceDistributions
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.expertId = try c.decode(String.self, forKey: .expertId)
        self.modelVersion = try c.decodeIfPresent(String.self, forKey: .modelVersion) ?? "v10.0"
        self.trainingSampleCount = try c.decodeIfPresent(Int.self, forKey: .trainingSampleCount) ?? 0
        self.validationMetrics = (try? c.decodeIfPresent(ExpertValidationMetrics.self, forKey: .validationMetrics)) ?? ExpertValidationMetrics()
        self.heads = try c.decodeIfPresent([ExpertHeadArtifact].self, forKey: .heads) ?? []
        self.referenceDistributions = try c.decodeIfPresent([String: ReferenceDistributionSpec].self, forKey: .referenceDistributions) ?? [:]
    }

    public func head(named headId: String) -> ExpertHeadArtifact? {
        heads.first(where: { $0.headId == headId })
    }
}

// MARK: - Sports Doctor Graph & Cross-Expert Conference Schema (Section 2.1 & 2.8)

public struct TelemetryConditionRule: Codable, Sendable, Equatable {
    public let feature: String
    public let op: String // "gte" | "gt" | "lte" | "lt" | "eq" | "abs_gte"
    public let threshold: Double
    public let weight: Double
    public let evidenceTemplate: String

    enum CodingKeys: String, CodingKey {
        case feature
        case op
        case threshold
        case weight
        case evidenceTemplate = "evidence_template"
    }

    public init(
        feature: String,
        op: String,
        threshold: Double,
        weight: Double = 1.0,
        evidenceTemplate: String
    ) {
        self.feature = feature
        self.op = op
        self.threshold = threshold
        self.weight = weight
        self.evidenceTemplate = evidenceTemplate
    }
}

public struct ClinicalDiagnosticRule: Codable, Sendable, Equatable, Identifiable {
    public var id: String { ruleId }
    public let ruleId: String
    public let sports: [String]
    public let requiredBaseGroups: [String]
    public let secondaryBaseGroups: [String]
    public let asymmetrySensitive: Bool
    public let telemetryConditions: [TelemetryConditionRule]
    public let severityEscalationOnSharp: Bool
    public let baseRiskTier: ClinicalRiskTier
    public let headline: String
    public let physiologicalMechanism: String
    public let differentialCheck: String
    public let recoveryProtocol: [String]
    public let nextSessionAdjustment: String
    public let redFlagWatch: String?

    enum CodingKeys: String, CodingKey {
        case ruleId = "rule_id"
        case sports
        case requiredBaseGroups = "required_base_groups"
        case secondaryBaseGroups = "secondary_base_groups"
        case asymmetrySensitive = "asymmetry_sensitive"
        case telemetryConditions = "telemetry_conditions"
        case severityEscalationOnSharp = "severity_escalation_on_sharp"
        case baseRiskTier = "base_risk_tier"
        case headline
        case physiologicalMechanism = "physiological_mechanism"
        case differentialCheck = "differential_check"
        case recoveryProtocol = "recovery_protocol"
        case nextSessionAdjustment = "next_session_adjustment"
        case redFlagWatch = "red_flag_watch"
    }

    public init(
        ruleId: String,
        sports: [String],
        requiredBaseGroups: [String],
        secondaryBaseGroups: [String] = [],
        asymmetrySensitive: Bool = false,
        telemetryConditions: [TelemetryConditionRule] = [],
        severityEscalationOnSharp: Bool = true,
        baseRiskTier: ClinicalRiskTier = .amber,
        headline: String,
        physiologicalMechanism: String,
        differentialCheck: String,
        recoveryProtocol: [String],
        nextSessionAdjustment: String,
        redFlagWatch: String? = nil
    ) {
        self.ruleId = ruleId
        self.sports = sports
        self.requiredBaseGroups = requiredBaseGroups
        self.secondaryBaseGroups = secondaryBaseGroups
        self.asymmetrySensitive = asymmetrySensitive
        self.telemetryConditions = telemetryConditions
        self.severityEscalationOnSharp = severityEscalationOnSharp
        self.baseRiskTier = baseRiskTier
        self.headline = headline
        self.physiologicalMechanism = physiologicalMechanism
        self.differentialCheck = differentialCheck
        self.recoveryProtocol = recoveryProtocol
        self.nextSessionAdjustment = nextSessionAdjustment
        self.redFlagWatch = redFlagWatch
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.ruleId = try c.decode(String.self, forKey: .ruleId)
        self.sports = try c.decodeIfPresent([String].self, forKey: .sports) ?? []
        self.requiredBaseGroups = try c.decodeIfPresent([String].self, forKey: .requiredBaseGroups) ?? []
        self.secondaryBaseGroups = try c.decodeIfPresent([String].self, forKey: .secondaryBaseGroups) ?? []
        self.asymmetrySensitive = try c.decodeIfPresent(Bool.self, forKey: .asymmetrySensitive) ?? false
        self.telemetryConditions = try c.decodeIfPresent([TelemetryConditionRule].self, forKey: .telemetryConditions) ?? []
        self.severityEscalationOnSharp = try c.decodeIfPresent(Bool.self, forKey: .severityEscalationOnSharp) ?? true
        self.baseRiskTier = try c.decodeIfPresent(ClinicalRiskTier.self, forKey: .baseRiskTier) ?? .amber
        self.headline = try c.decode(String.self, forKey: .headline)
        self.physiologicalMechanism = try c.decode(String.self, forKey: .physiologicalMechanism)
        self.differentialCheck = try c.decodeIfPresent(String.self, forKey: .differentialCheck) ?? ""
        self.recoveryProtocol = try c.decodeIfPresent([String].self, forKey: .recoveryProtocol) ?? []
        self.nextSessionAdjustment = try c.decodeIfPresent(String.self, forKey: .nextSessionAdjustment) ?? ""
        self.redFlagWatch = try c.decodeIfPresent(String.self, forKey: .redFlagWatch)
    }
}

public struct SportsDoctorGraphSpec: Codable, Sendable, Equatable {
    public let version: String
    public let recurrenceWindowDays: Int
    public let recurrenceEscalationThreshold: Int
    public let rules: [ClinicalDiagnosticRule]

    enum CodingKeys: String, CodingKey {
        case version
        case recurrenceWindowDays = "recurrence_window_days"
        case recurrenceEscalationThreshold = "recurrence_escalation_threshold"
        case rules
    }

    public init(
        version: String = "v10.0",
        recurrenceWindowDays: Int = 14,
        recurrenceEscalationThreshold: Int = 2,
        rules: [ClinicalDiagnosticRule]
    ) {
        self.version = version
        self.recurrenceWindowDays = recurrenceWindowDays
        self.recurrenceEscalationThreshold = recurrenceEscalationThreshold
        self.rules = rules
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.version = try c.decodeIfPresent(String.self, forKey: .version) ?? "v10.0"
        self.recurrenceWindowDays = try c.decodeIfPresent(Int.self, forKey: .recurrenceWindowDays) ?? 14
        self.recurrenceEscalationThreshold = try c.decodeIfPresent(Int.self, forKey: .recurrenceEscalationThreshold) ?? 2
        self.rules = try c.decodeIfPresent([ClinicalDiagnosticRule].self, forKey: .rules) ?? []
    }
}

public struct ReadinessWeightsSpec: Codable, Sendable, Equatable {
    public let sleepWeight: Double
    public let loadDurabilityWeight: Double
    public let sorenessClinicalWeight: Double

    enum CodingKeys: String, CodingKey {
        case sleepWeight = "sleep_weight"
        case loadDurabilityWeight = "load_durability_weight"
        case sorenessClinicalWeight = "soreness_clinical_weight"
    }

    public init(sleepWeight: Double = 0.42, loadDurabilityWeight: Double = 0.30, sorenessClinicalWeight: Double = 0.28) {
        self.sleepWeight = sleepWeight
        self.loadDurabilityWeight = loadDurabilityWeight
        self.sorenessClinicalWeight = sorenessClinicalWeight
    }
}

public struct DecisionThresholdsSpec: Codable, Sendable, Equatable {
    public let greenMin: Double
    public let amberMin: Double

    enum CodingKeys: String, CodingKey {
        case greenMin = "green_min"
        case amberMin = "amber_min"
    }

    public init(greenMin: Double = 72.0, amberMin: Double = 45.0) {
        self.greenMin = greenMin
        self.amberMin = amberMin
    }
}

public struct CrossExpertConferenceConfig: Codable, Sendable, Equatable {
    public let version: String
    public let readinessWeights: ReadinessWeightsSpec
    public let decisionThresholds: DecisionThresholdsSpec

    enum CodingKeys: String, CodingKey {
        case version
        case readinessWeights = "readiness_weights"
        case decisionThresholds = "decision_thresholds"
    }

    public init(
        version: String = "v10.0",
        readinessWeights: ReadinessWeightsSpec = ReadinessWeightsSpec(),
        decisionThresholds: DecisionThresholdsSpec = DecisionThresholdsSpec()
    ) {
        self.version = version
        self.readinessWeights = readinessWeights
        self.decisionThresholds = decisionThresholds
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.version = try c.decodeIfPresent(String.self, forKey: .version) ?? "v10.0"
        self.readinessWeights = try c.decodeIfPresent(ReadinessWeightsSpec.self, forKey: .readinessWeights) ?? ReadinessWeightsSpec()
        self.decisionThresholds = try c.decodeIfPresent(DecisionThresholdsSpec.self, forKey: .decisionThresholds) ?? DecisionThresholdsSpec()
    }
}

/// Flexible canonical region container (decodes either `[String]` or `[CanonicalRegionEntry]`).
public struct CanonicalRegionsCatalogSpec: Codable, Sendable, Equatable {
    public let frontIds: [String]
    public let backIds: [String]

    enum CodingKeys: String, CodingKey {
        case front
        case back
    }

    private struct RegionObj: Decodable {
        let region_id: String?
        let regionId: String?
        let id: String?
        var resolvedId: String? { region_id ?? regionId ?? id }
    }

    public init(frontIds: [String], backIds: [String]) {
        self.frontIds = frontIds
        self.backIds = backIds
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let strs = try? c.decode([String].self, forKey: .front) {
            self.frontIds = strs
        } else if let objs = try? c.decode([RegionObj].self, forKey: .front) {
            self.frontIds = objs.compactMap(\.resolvedId)
        } else {
            self.frontIds = CanonicalBodyRegion.frontCatalog.map(\.regionId)
        }

        if let strs = try? c.decode([String].self, forKey: .back) {
            self.backIds = strs
        } else if let objs = try? c.decode([RegionObj].self, forKey: .back) {
            self.backIds = objs.compactMap(\.resolvedId)
        } else {
            self.backIds = CanonicalBodyRegion.backCatalog.map(\.regionId)
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(frontIds, forKey: .front)
        try c.encode(backIds, forKey: .back)
    }
}

public struct ExpertsModelBundle: Codable, Sendable, Equatable {
    public let schemaVersion: String
    public let trainedAtUtc: String
    public let isExampleFallback: Bool
    public let canonicalRegions: CanonicalRegionsCatalogSpec?
    public let experts: [String: ExpertModelArtifact]
    public let sportsDoctorGraph: SportsDoctorGraphSpec
    public let crossExpertConference: CrossExpertConferenceConfig

    enum CodingKeys: String, CodingKey {
        case schemaVersion = "schema_version"
        case trainedAtUtc = "trained_at_utc"
        case isExampleFallback = "is_example_fallback"
        case canonicalRegions = "canonical_regions"
        case experts
        case sportsDoctorGraph = "sports_doctor_graph"
        case crossExpertConference = "cross_expert_conference"
    }

    public init(
        schemaVersion: String = "v10.0",
        trainedAtUtc: String = "2026-12-20T00:00:00Z",
        isExampleFallback: Bool = true,
        canonicalRegions: CanonicalRegionsCatalogSpec? = nil,
        experts: [String: ExpertModelArtifact],
        sportsDoctorGraph: SportsDoctorGraphSpec,
        crossExpertConference: CrossExpertConferenceConfig = CrossExpertConferenceConfig()
    ) {
        self.schemaVersion = schemaVersion
        self.trainedAtUtc = trainedAtUtc
        self.isExampleFallback = isExampleFallback
        self.canonicalRegions = canonicalRegions
        self.experts = experts
        self.sportsDoctorGraph = sportsDoctorGraph
        self.crossExpertConference = crossExpertConference
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.schemaVersion = try c.decodeIfPresent(String.self, forKey: .schemaVersion) ?? "v10.0"
        self.trainedAtUtc = try c.decodeIfPresent(String.self, forKey: .trainedAtUtc) ?? ""
        self.isExampleFallback = try c.decodeIfPresent(Bool.self, forKey: .isExampleFallback) ?? true
        self.canonicalRegions = try? c.decodeIfPresent(CanonicalRegionsCatalogSpec.self, forKey: .canonicalRegions)
        self.experts = try c.decodeIfPresent([String: ExpertModelArtifact].self, forKey: .experts) ?? [:]
        self.sportsDoctorGraph = try c.decodeIfPresent(SportsDoctorGraphSpec.self, forKey: .sportsDoctorGraph)
            ?? ExpertsModelBundle.embeddedFallback.sportsDoctorGraph
        self.crossExpertConference = try c.decodeIfPresent(CrossExpertConferenceConfig.self, forKey: .crossExpertConference)
            ?? CrossExpertConferenceConfig()
    }

    public func artifact(for domain: ExpertDomain) -> ExpertModelArtifact? {
        experts[domain.rawValue]
    }
}

// MARK: - Thread-Safe Runtime Weights Store (Section 1.2)

public enum ExpertWeightsStore {
    private struct State: Sendable {
        var bundle: ExpertsModelBundle
        var isUsingLocalWeights: Bool
    }

    private static let lock = OSAllocatedUnfairLock(
        initialState: State(bundle: ExpertsModelBundle.embeddedFallback, isUsingLocalWeights: false)
    )

    public static var current: ExpertsModelBundle {
        get { lock.withLock { $0.bundle } }
        set {
            lock.withLock {
                $0.bundle = newValue
                $0.isUsingLocalWeights = !newValue.isExampleFallback
            }
        }
    }

    public static var isUsingLocalWeights: Bool {
        lock.withLock { $0.isUsingLocalWeights }
    }

    /// Loads `experts_weights.local.json` → `experts_weights.example.json` → `embeddedFallback`.
    @discardableResult
    public static func loadAtLaunch(bundle: Bundle = .main) -> Bool {
        if let localURL = bundle.url(forResource: "experts_weights.local", withExtension: "json"),
           load(from: localURL, isLocal: true) {
            return true
        }
        if let exampleURL = bundle.url(forResource: "experts_weights.example", withExtension: "json"),
           load(from: exampleURL, isLocal: false) {
            return true
        }
        resetToEmbeddedFallback()
        return false
    }

    @discardableResult
    public static func load(from url: URL, isLocal: Bool? = nil) -> Bool {
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(ExpertsModelBundle.self, from: data) else {
            return false
        }
        let resolvedLocal = isLocal ?? !decoded.isExampleFallback
        lock.withLock {
            $0.bundle = decoded
            $0.isUsingLocalWeights = resolvedLocal
        }
        return true
    }

    public static func resetToEmbeddedFallback() {
        lock.withLock {
            $0.bundle = .embeddedFallback
            $0.isUsingLocalWeights = false
        }
    }
}

// MARK: - Pure-Swift Zero-PII Embedded Fallback Bundle (Population Defaults + Full Domain Clinical Graph)

public extension ExpertsModelBundle {
    static let embeddedFallback: ExpertsModelBundle = ExpertsModelBundle(
        schemaVersion: "v10.0",
        trainedAtUtc: "2026-12-20T00:00:00Z",
        isExampleFallback: true,
        canonicalRegions: CanonicalRegionsCatalogSpec(
            frontIds: CanonicalBodyRegion.frontCatalog.map(\.regionId),
            backIds: CanonicalBodyRegion.backCatalog.map(\.regionId)
        ),
        experts: [
            ExpertDomain.sleep.rawValue: fallbackSleepExpert,
            ExpertDomain.running.rawValue: fallbackRunningExpert,
            ExpertDomain.swimming.rawValue: fallbackSwimmingExpert,
            ExpertDomain.cycling.rawValue: fallbackCyclingExpert,
            ExpertDomain.athleteTwin.rawValue: fallbackAthleteTwinExpert,
        ],
        sportsDoctorGraph: SportsDoctorGraphSpec(
            version: "v10.0",
            recurrenceWindowDays: 14,
            recurrenceEscalationThreshold: 2,
            rules: fallbackSportsDoctorRules
        ),
        crossExpertConference: CrossExpertConferenceConfig()
    )

    private static var fallbackSleepExpert: ExpertModelArtifact {
        let features: [FeatureNormSpec] = [
            FeatureNormSpec(name: "nn_hr_bpm", imputeValue: 52.0, mean: 52.0, std: 4.0),
            FeatureNormSpec(name: "nn_hr_roll7_bpm", imputeValue: 52.0, mean: 52.0, std: 3.0),
            FeatureNormSpec(name: "hrv_zscore_28d", imputeValue: 0.0, mean: 0.0, std: 1.0),
            FeatureNormSpec(name: "hrv_rmssd_diff_7d", imputeValue: 10.0, mean: 10.0, std: 4.0),
            FeatureNormSpec(name: "hr_dip_slope_first_3h", imputeValue: -1.1, mean: -1.1, std: 1.0),
            FeatureNormSpec(name: "onset_stress_60m_mean", imputeValue: 28.0, mean: 28.0, std: 10.0),
            FeatureNormSpec(name: "in_sleep_stress_mean", imputeValue: 19.0, mean: 19.0, std: 5.0),
            FeatureNormSpec(name: "asleep_min", imputeValue: 420.0, mean: 420.0, std: 65.0),
            FeatureNormSpec(name: "late_c3_c5_rem_min", imputeValue: 40.0, mean: 40.0, std: 25.0),
            FeatureNormSpec(name: "sleep_debt_3d_min", imputeValue: 110.0, mean: 110.0, std: 90.0),
            FeatureNormSpec(name: "is_post_return_window", imputeValue: 0.0, mean: 0.1, std: 0.3),
            FeatureNormSpec(name: "cycle_trimp_lag0", imputeValue: 0.0, mean: 20.0, std: 55.0),
        ]
        let importances: [FeatureImportanceSpec] = [
            FeatureImportanceSpec(feature: "onset_stress_60m_mean", importance: 0.28, directionSign: -1.0, highLabel: "pre-bed tension stayed elevated", lowLabel: "calm final hour before sleep"),
            FeatureImportanceSpec(feature: "hrv_zscore_28d", importance: 0.24, directionSign: 1.0, highLabel: "overnight HRV sat above baseline", lowLabel: "overnight HRV dipped below baseline"),
            FeatureImportanceSpec(feature: "nn_hr_bpm", importance: 0.22, directionSign: -1.0, highLabel: "sleeping low heart rate stayed elevated", lowLabel: "sleeping heart rate settled low"),
            FeatureImportanceSpec(feature: "asleep_min", importance: 0.18, directionSign: 1.0, highLabel: "full restorative sleep duration", lowLabel: "short sleep cut off late-night recovery"),
            FeatureImportanceSpec(feature: "hrv_rmssd_diff_7d", importance: 0.15, directionSign: 1.0, highLabel: "healthy day-to-day HRV rhythm", lowLabel: "day-to-day HRV flattened rigid"),
            FeatureImportanceSpec(feature: "is_post_return_window", importance: 0.12, directionSign: -1.0, highLabel: "post-travel clock drag active", lowLabel: "steady local time-zone rhythm"),
        ]
        return ExpertModelArtifact(
            expertId: ExpertDomain.sleep.rawValue,
            trainingSampleCount: 0,
            heads: [
                ExpertHeadArtifact(
                    headId: "tonight_floor_bpm",
                    taskType: "regression",
                    targetUnit: "bpm",
                    outputClip: [38.0, 72.0],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: 52.0,
                        weights: [1.6, 1.2, -0.5, -0.2, 0.3, 1.1, 0.8, -0.3, -0.1, 0.3, 0.6, 0.7]
                    ),
                    ensembleBlend: EnsembleBlendSpec(mlpWeight: 0.0, linearWeight: 1.0, onlineRlsWeight: 0.30),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [0, 1, 5, 6, 11])
                ),
                ExpertHeadArtifact(
                    headId: "crash_3d_prob",
                    taskType: "binary_classification",
                    targetUnit: "prob",
                    outputClip: [0.01, 0.99],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: -1.5,
                        weights: [0.55, 0.25, -0.55, -0.65, 0.35, 0.45, 0.75, -0.20, -0.15, 0.25, 0.50, 0.20]
                    ),
                    ensembleBlend: EnsembleBlendSpec(mlpWeight: 0.0, linearWeight: 1.0, onlineRlsWeight: 0.25),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [2, 3, 4, 6, 10])
                ),
                ExpertHeadArtifact(
                    headId: "sleep_quality_score",
                    taskType: "regression",
                    targetUnit: "score",
                    outputClip: [15.0, 99.0],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: 74.0,
                        weights: [-6.5, -2.5, 6.0, 3.0, -2.5, -6.0, -5.5, 5.5, 3.5, -4.0, -3.5, -2.0]
                    ),
                    ensembleBlend: EnsembleBlendSpec(mlpWeight: 0.0, linearWeight: 1.0, onlineRlsWeight: 0.30),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [0, 2, 5, 6, 7])
                ),
            ],
            referenceDistributions: [
                "nn_hr_bpm": ReferenceDistributionSpec(p10: 47.0, p25: 49.5, p50: 52.0, p75: 55.0, p90: 58.0, mean: 52.0, std: 4.0, n: 100),
                "hrv_mean_ms": ReferenceDistributionSpec(p10: 58.0, p25: 66.0, p50: 75.0, p75: 84.0, p90: 93.0, mean: 75.0, std: 12.0, n: 100),
            ]
        )
    }

    private static var fallbackRunningExpert: ExpertModelArtifact {
        let features: [FeatureNormSpec] = [
            FeatureNormSpec(name: "distance_mi", imputeValue: 3.5, mean: 3.5, std: 1.5),
            FeatureNormSpec(name: "pct_hrmax", imputeValue: 82.0, mean: 82.0, std: 7.0),
            FeatureNormSpec(name: "z4_z5_pct", imputeValue: 45.0, mean: 45.0, std: 25.0),
            FeatureNormSpec(name: "gct_drift_pct", imputeValue: 1.5, mean: 1.5, std: 3.5),
            FeatureNormSpec(name: "cadence_drift_pct", imputeValue: -1.0, mean: -1.0, std: 2.5),
            FeatureNormSpec(name: "aerobic_decoupling_pct", imputeValue: 4.0, mean: 4.0, std: 4.5),
            FeatureNormSpec(name: "long_break_count_gt30s", imputeValue: 1.0, mean: 1.5, std: 2.0),
            FeatureNormSpec(name: "post_stop_gct_delta_ms", imputeValue: -3.0, mean: -3.0, std: 5.0),
            FeatureNormSpec(name: "post_stop_ef_delta_pct", imputeValue: 3.0, mean: 3.0, std: 5.0),
            FeatureNormSpec(name: "prior_hrv_zscore_28d", imputeValue: 0.0, mean: 0.0, std: 1.0),
            FeatureNormSpec(name: "prior_lemurs_nadir_pct", imputeValue: 65.0, mean: 65.0, std: 18.0),
        ]
        let importances: [FeatureImportanceSpec] = [
            FeatureImportanceSpec(feature: "gct_drift_pct", importance: 0.28, directionSign: -1.0, highLabel: "ground time lengthened late in the run", lowLabel: "foot strike stayed quick through the finish"),
            FeatureImportanceSpec(feature: "aerobic_decoupling_pct", importance: 0.25, directionSign: -1.0, highLabel: "heart rate drifted upward against pace", lowLabel: "pace and heart rate stayed tightly coupled"),
            FeatureImportanceSpec(feature: "long_break_count_gt30s", importance: 0.18, directionSign: -1.0, highLabel: "multiple walk recovery breaks were needed", lowLabel: "steady continuous rhythm without long breaks"),
            FeatureImportanceSpec(feature: "prior_hrv_zscore_28d", importance: 0.16, directionSign: 1.0, highLabel: "strong overnight recovery backed this run", lowLabel: "lower overnight recovery raised cardiac cost"),
            FeatureImportanceSpec(feature: "z4_z5_pct", importance: 0.14, directionSign: -1.0, highLabel: "heavy share of high-intensity effort", lowLabel: "controlled aerobic heart-rate pacing"),
        ]
        return ExpertModelArtifact(
            expertId: ExpertDomain.running.rawValue,
            trainingSampleCount: 0,
            heads: [
                ExpertHeadArtifact(
                    headId: "session_durability_score",
                    taskType: "regression",
                    targetUnit: "score",
                    outputClip: [20.0, 98.0],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: 74.0,
                        weights: [2.0, -3.0, -3.5, -7.0, 3.5, -7.5, -3.5, -2.5, 3.0, 4.0, -3.0]
                    ),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [1, 3, 5, 6, 9])
                ),
                ExpertHeadArtifact(
                    headId: "late_fade_risk",
                    taskType: "binary_classification",
                    targetUnit: "prob",
                    outputClip: [0.02, 0.98],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: -0.7,
                        weights: [0.20, 0.35, 0.35, 0.85, -0.40, 0.80, 0.35, 0.25, -0.30, -0.45, 0.35]
                    ),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [3, 5, 6, 9, 10])
                ),
                ExpertHeadArtifact(
                    headId: "stop_fatigue_prob",
                    taskType: "binary_classification",
                    targetUnit: "prob",
                    outputClip: [0.02, 0.98],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: -0.8,
                        weights: [0.15, 0.45, 0.30, 0.55, -0.30, 0.65, 0.85, 0.35, -0.45, -0.40, 0.25]
                    ),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [3, 5, 6, 7, 8])
                ),
            ],
            referenceDistributions: [
                "road_gct_ms": ReferenceDistributionSpec(p10: 252.0, p25: 262.0, p50: 274.0, p75: 286.0, p90: 298.0, mean: 274.0, std: 14.0, n: 50),
                "road_cadence_spm": ReferenceDistributionSpec(p10: 146.0, p25: 152.0, p50: 158.0, p75: 164.0, p90: 170.0, mean: 158.0, std: 8.0, n: 50),
            ]
        )
    }

    private static var fallbackSwimmingExpert: ExpertModelArtifact {
        let features: [FeatureNormSpec] = [
            FeatureNormSpec(name: "duration_min", imputeValue: 30.0, mean: 30.0, std: 12.0),
            FeatureNormSpec(name: "avg_speed_mps", imputeValue: 0.70, mean: 0.70, std: 0.12),
            FeatureNormSpec(name: "avg_hr_bpm", imputeValue: 112.0, mean: 112.0, std: 12.0),
            FeatureNormSpec(name: "dps_m_per_cycle", imputeValue: 2.20, mean: 2.20, std: 0.25),
            FeatureNormSpec(name: "stroke_rate_cpm", imputeValue: 18.5, mean: 18.5, std: 2.0),
            FeatureNormSpec(name: "water_temp_c", imputeValue: 16.0, mean: 16.0, std: 2.5),
            FeatureNormSpec(name: "is_morning_swim", imputeValue: 0.0, mean: 0.25, std: 0.43),
            FeatureNormSpec(name: "prior_hrv_zscore_28d", imputeValue: 0.0, mean: 0.0, std: 1.0),
        ]
        let importances: [FeatureImportanceSpec] = [
            FeatureImportanceSpec(feature: "dps_m_per_cycle", importance: 0.30, directionSign: 1.0, highLabel: "long, clean distance per stroke", lowLabel: "shorter stroke length under chop or fatigue"),
            FeatureImportanceSpec(feature: "avg_hr_bpm", importance: 0.26, directionSign: -1.0, highLabel: "higher swim heart rate than usual", lowLabel: "calm, economical swim heart rate"),
            FeatureImportanceSpec(feature: "avg_speed_mps", importance: 0.22, directionSign: 1.0, highLabel: "strong steady open-water pace", lowLabel: "slower pace against current or cold"),
            FeatureImportanceSpec(feature: "is_morning_swim", importance: 0.15, directionSign: 1.0, highLabel: "morning daylight swim pulled your body clock earlier", lowLabel: "midday swim window"),
        ]
        return ExpertModelArtifact(
            expertId: ExpertDomain.swimming.rawValue,
            trainingSampleCount: 0,
            heads: [
                ExpertHeadArtifact(
                    headId: "swim_efficiency_score",
                    taskType: "regression",
                    targetUnit: "score",
                    outputClip: [25.0, 98.0],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: 76.0,
                        weights: [2.5, 6.5, -5.5, 7.0, 1.0, 1.5, 2.0, 2.0]
                    ),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [1, 2, 3, 5])
                ),
                ExpertHeadArtifact(
                    headId: "recovery_boost_prob",
                    taskType: "binary_classification",
                    targetUnit: "prob",
                    outputClip: [0.05, 0.95],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: 0.4,
                        weights: [0.15, 0.20, -0.45, 0.25, -0.10, -0.15, 0.55, 0.35]
                    ),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [0, 2, 5, 6])
                ),
            ],
            referenceDistributions: [
                "dps_m_per_cycle": ReferenceDistributionSpec(p10: 1.90, p25: 2.05, p50: 2.20, p75: 2.35, p90: 2.50, mean: 2.20, std: 0.22, n: 40),
                "swim_hr_bpm": ReferenceDistributionSpec(p10: 98.0, p25: 104.0, p50: 112.0, p75: 120.0, p90: 128.0, mean: 112.0, std: 11.0, n: 40),
            ]
        )
    }

    private static var fallbackCyclingExpert: ExpertModelArtifact {
        let features: [FeatureNormSpec] = [
            FeatureNormSpec(name: "duration_min", imputeValue: 110.0, mean: 110.0, std: 40.0),
            FeatureNormSpec(name: "ascent_m", imputeValue: 450.0, mean: 450.0, std: 220.0),
            FeatureNormSpec(name: "avg_hr_bpm", imputeValue: 138.0, mean: 138.0, std: 12.0),
            FeatureNormSpec(name: "trimp_exp", imputeValue: 150.0, mean: 150.0, std: 65.0),
            FeatureNormSpec(name: "z4_z5_pct", imputeValue: 12.0, mean: 12.0, std: 10.0),
            FeatureNormSpec(name: "aerobic_decoupling_pct", imputeValue: 2.0, mean: 2.0, std: 8.0),
            FeatureNormSpec(name: "prior_hrv_zscore_28d", imputeValue: 0.0, mean: 0.0, std: 1.0),
            FeatureNormSpec(name: "prior_is_post_return", imputeValue: 0.0, mean: 0.1, std: 0.3),
        ]
        let importances: [FeatureImportanceSpec] = [
            FeatureImportanceSpec(feature: "trimp_exp", importance: 0.34, directionSign: -1.0, highLabel: "big ride load raises tonight's recovery demand", lowLabel: "moderate ride load leaves an easy overnight reset"),
            FeatureImportanceSpec(feature: "ascent_m", importance: 0.25, directionSign: -1.0, highLabel: "heavy sustained climbing fatigue", lowLabel: "flatter route spared leg glycogen"),
            FeatureImportanceSpec(feature: "avg_hr_bpm", importance: 0.22, directionSign: -1.0, highLabel: "elevated climbing heart rate", lowLabel: "calm climbing heart rate shows strong fitness"),
            FeatureImportanceSpec(feature: "prior_is_post_return", importance: 0.14, directionSign: -1.0, highLabel: "post-travel timing amplifies ride fatigue", lowLabel: "steady local schedule"),
        ]
        return ExpertModelArtifact(
            expertId: ExpertDomain.cycling.rawValue,
            trainingSampleCount: 0,
            heads: [
                ExpertHeadArtifact(
                    headId: "next_night_floor_delta_bpm",
                    taskType: "regression",
                    targetUnit: "bpm",
                    outputClip: [-3.0, 8.0],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: 1.8,
                        weights: [0.65, 0.55, 0.40, 1.15, 0.35, 0.20, -0.35, 0.65]
                    ),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [0, 1, 2, 3])
                ),
                ExpertHeadArtifact(
                    headId: "durability_score",
                    taskType: "regression",
                    targetUnit: "score",
                    outputClip: [25.0, 98.0],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: 76.0,
                        weights: [2.0, 3.5, -6.5, -2.5, -3.0, -5.5, 3.0, -2.5]
                    ),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [1, 2, 3, 5])
                ),
                ExpertHeadArtifact(
                    headId: "sleep_hangover_prob",
                    taskType: "binary_classification",
                    targetUnit: "prob",
                    outputClip: [0.05, 0.95],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: 0.3,
                        weights: [0.45, 0.40, 0.30, 0.95, 0.25, 0.15, -0.35, 0.55]
                    ),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [0, 1, 3, 7])
                ),
            ],
            referenceDistributions: [
                "climb_hr_bpm": ReferenceDistributionSpec(p10: 138.0, p25: 145.0, p50: 154.0, p75: 162.0, p90: 168.0, mean: 154.0, std: 10.0, n: 15),
            ]
        )
    }

    private static var fallbackAthleteTwinExpert: ExpertModelArtifact {
        let features: [FeatureNormSpec] = [
            FeatureNormSpec(name: "sleep_quality_score", imputeValue: 74.0, mean: 74.0, std: 14.0),
            FeatureNormSpec(name: "sleep_crash_3d_prob", imputeValue: 0.15, mean: 0.15, std: 0.18),
            FeatureNormSpec(name: "nn_hr_bpm", imputeValue: 52.0, mean: 52.0, std: 4.0),
            FeatureNormSpec(name: "hrv_zscore_28d", imputeValue: 0.0, mean: 0.0, std: 1.0),
            FeatureNormSpec(name: "hrv_rmssd_diff_7d", imputeValue: 10.0, mean: 10.0, std: 4.0),
            FeatureNormSpec(name: "onset_stress_60m_mean", imputeValue: 28.0, mean: 28.0, std: 10.0),
            FeatureNormSpec(name: "sleep_debt_3d_min", imputeValue: 110.0, mean: 110.0, std: 90.0),
            FeatureNormSpec(name: "is_post_return_window", imputeValue: 0.0, mean: 0.1, std: 0.3),
            FeatureNormSpec(name: "cycle_trimp_3d", imputeValue: 0.0, mean: 40.0, std: 80.0),
            FeatureNormSpec(name: "recent_7d_sore_region_count", imputeValue: 0.0, mean: 0.5, std: 1.2),
            FeatureNormSpec(name: "recent_7d_sharp_pain_flag", imputeValue: 0.0, mean: 0.1, std: 0.3),
            FeatureNormSpec(name: "recent_14d_recurring_region_count", imputeValue: 0.0, mean: 0.2, std: 0.6),
        ]
        let importances: [FeatureImportanceSpec] = [
            FeatureImportanceSpec(feature: "sleep_quality_score", importance: 0.28, directionSign: 1.0, highLabel: "strong overnight restoration", lowLabel: "strained sleep cut into recovery"),
            FeatureImportanceSpec(feature: "hrv_rmssd_diff_7d", importance: 0.20, directionSign: 1.0, highLabel: "flexible day-to-day HRV bounce", lowLabel: "flattened HRV swing flashes early warning"),
            FeatureImportanceSpec(feature: "recent_7d_sharp_pain_flag", importance: 0.18, directionSign: -1.0, highLabel: "sharp body-map spot warrants protection", lowLabel: "no sharp soreness flags"),
            FeatureImportanceSpec(feature: "cycle_trimp_3d", importance: 0.16, directionSign: -1.0, highLabel: "heavy recent ride load still clearing", lowLabel: "fresh multi-sport load balance"),
            FeatureImportanceSpec(feature: "is_post_return_window", importance: 0.14, directionSign: -1.0, highLabel: "first week back from travel needs pacing", lowLabel: "settled home rhythm"),
        ]
        return ExpertModelArtifact(
            expertId: ExpertDomain.athleteTwin.rawValue,
            trainingSampleCount: 0,
            heads: [
                ExpertHeadArtifact(
                    headId: "holistic_readiness_score",
                    taskType: "regression",
                    targetUnit: "score",
                    outputClip: [10.0, 99.0],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: 74.0,
                        weights: [8.5, -7.0, -4.5, 5.0, 3.5, -4.0, -3.5, -4.5, -3.5, -3.5, -6.5, -4.5]
                    ),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [0, 2, 3, 4, 8])
                ),
                ExpertHeadArtifact(
                    headId: "overreaching_7d_prob",
                    taskType: "binary_classification",
                    targetUnit: "prob",
                    outputClip: [0.02, 0.98],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: -1.4,
                        weights: [-0.55, 0.70, 0.45, -0.50, -0.60, 0.40, 0.35, 0.55, 0.40, 0.25, 0.45, 0.35]
                    ),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [1, 3, 4, 7, 8])
                ),
                ExpertHeadArtifact(
                    headId: "soreness_escalation_prob",
                    taskType: "binary_classification",
                    targetUnit: "prob",
                    outputClip: [0.02, 0.98],
                    features: features,
                    linearModel: LinearModelSpec(
                        intercept: -1.6,
                        weights: [-0.30, 0.35, 0.20, -0.35, -0.25, 0.20, 0.40, 0.25, 0.20, 0.65, 0.95, 0.85]
                    ),
                    featureImportance: importances,
                    onlineLearning: OnlineLearningConfig(enabled: true, algorithm: "rls", compactFeatureIndices: [6, 9, 10, 11])
                ),
            ],
            referenceDistributions: [:]
        )
    }

    private static var fallbackSportsDoctorRules: [ClinicalDiagnosticRule] {
        [
            // RUNNING RULES
            ClinicalDiagnosticRule(
                ruleId: "run_calf_gct_fade",
                sports: ["road_run", "trail_run", "track_run", "running"],
                requiredBaseGroups: ["calf"],
                secondaryBaseGroups: ["achilles", "ankle_foot"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "gct_drift_pct", op: "gte", threshold: 3.0, weight: 1.4, evidenceTemplate: "ground contact time rose {gct_drift_pct:+.1f}% late in the run"),
                    TelemetryConditionRule(feature: "long_break_count_gt30s", op: "gte", threshold: 1.0, weight: 0.8, evidenceTemplate: "with {long_break_count_gt30s:.0f} recovery walk break(s)"),
                    TelemetryConditionRule(feature: "ascent_m", op: "gte", threshold: 100.0, weight: 0.9, evidenceTemplate: "across {ascent_m:.0f} m of climbing"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Calf Spring Load & Late-Run Stiffness",
                physiologicalMechanism: "Your calf muscles absorbed heavy braking and push-off work as {evidence}. As the lower leg fatigues, foot contact lengthens and the soleus and Achilles carry extra elastic load.",
                differentialCheck: "Broad two-sided muscle tightness that loosens during an easy warm-up points to normal workout soreness; pinpoint one-sided tenderness or sharp grab on push-off warrants strain caution.",
                recoveryProtocol: [
                    "Do 3×45s bent-knee and straight-knee calf isometric holds today to calm tendon and muscle tension.",
                    "Hydrate with electrolytes and protect 7.5+ hours of sleep tonight for tissue repair.",
                ],
                nextSessionAdjustment: "Keep your next run flat and relaxed in easy aerobic heart-rate zones (-25% distance), or swap in an easy swim while keeping cadence light and quick.",
                redFlagWatch: "Pause running for 3–5 days if sharp calf pain hits on your first steps tomorrow morning or you felt a sudden snap during push-off."
            ),
            ClinicalDiagnosticRule(
                ruleId: "run_achilles_elastic_load",
                sports: ["road_run", "trail_run", "track_run", "running"],
                requiredBaseGroups: ["achilles"],
                secondaryBaseGroups: ["calf", "ankle_foot"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "vertical_ratio_pct", op: "gte", threshold: 9.8, weight: 1.2, evidenceTemplate: "vertical bounce ratio reached {vertical_ratio_pct:.1f}%"),
                    TelemetryConditionRule(feature: "is_track_run", op: "gte", threshold: 0.5, weight: 1.1, evidenceTemplate: "during fast track repeats"),
                    TelemetryConditionRule(feature: "ascent_m", op: "gte", threshold: 120.0, weight: 0.9, evidenceTemplate: "on {ascent_m:.0f} m of hill climbing"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Achilles Tendon Elastic Overload",
                physiologicalMechanism: "High spring-recoil demand loaded your Achilles tendon as {evidence}. Tendons remodel slower than muscles and react to sudden bursts of speed, hills, or extra bounce.",
                differentialCheck: "Mild morning stiffness under 20 minutes that settles within 24 hours can be managed conservatively; stiffness lasting past 24 hours or focal thickening calls for immediate unloading.",
                recoveryProtocol: [
                    "Use flat-floor heavy isometric heel raises (4×45s) for pain relief; avoid aggressive hanging heel stretches if tender at the heel bone.",
                    "Wear supportive shoes with a slight heel drop around the house instead of walking barefoot.",
                ],
                nextSessionAdjustment: "Skip track speed and steep climbs for 48–72 hours; substitute an easy swim or short flat jog with a +5% quicker cadence.",
                redFlagWatch: "Stop running and seek sports-medicine evaluation if morning stiffness exceeds 30 minutes, worsens across days, or feels sharply focal."
            ),
            ClinicalDiagnosticRule(
                ruleId: "run_shin_impact_load",
                sports: ["road_run", "trail_run", "track_run", "running"],
                requiredBaseGroups: ["shin"],
                secondaryBaseGroups: ["ankle_foot", "calf"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "cadence_spm", op: "lte", threshold: 158.0, weight: 1.2, evidenceTemplate: "cadence averaged {cadence_spm:.0f} spm"),
                    TelemetryConditionRule(feature: "vertical_osc_mm", op: "gte", threshold: 90.0, weight: 1.0, evidenceTemplate: "vertical bounce averaged {vertical_osc_mm:.0f} mm"),
                    TelemetryConditionRule(feature: "descent_m", op: "gte", threshold: 80.0, weight: 0.9, evidenceTemplate: "over {descent_m:.0f} m of downhill braking"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Shin Impact & Tibial Braking Load",
                physiologicalMechanism: "Repetitive landing impact stressed the lower shin bone and surrounding muscles as {evidence}. Lower step rate and heavier landings raise shock up the tibia.",
                differentialCheck: "A broad muscular ache along the shin that warms up easily points to soft-tissue irritation; a pinpoint bony spot smaller than two fingers or pain hopping on one leg is a bone-stress warning.",
                recoveryProtocol: [
                    "Avoid hard concrete impact for 48 hours and perform gentle seated calf and shin-muscle strengthening.",
                    "Check shoe cushioning mileage and prioritize full sleep plus fueling for bone remodeling.",
                ],
                nextSessionAdjustment: "Shorten your stride with a +5–7% quicker cadence on softer flat surfaces, or cross-train with swimming or easy cycling.",
                redFlagWatch: "Do NOT run through pinpoint shin-bone pain, night ache, or pain when hopping on one foot—stop impact immediately and get a clinical check."
            ),
            ClinicalDiagnosticRule(
                ruleId: "run_knee_braking_load",
                sports: ["road_run", "trail_run", "track_run", "running"],
                requiredBaseGroups: ["knee"],
                secondaryBaseGroups: ["quad", "glute"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "descent_m", op: "gte", threshold: 80.0, weight: 1.3, evidenceTemplate: "absorbing {descent_m:.0f} m of downhill braking"),
                    TelemetryConditionRule(feature: "cadence_drift_pct", op: "lte", threshold: -2.5, weight: 1.1, evidenceTemplate: "cadence drifted {cadence_drift_pct:+.1f}% late in the run"),
                    TelemetryConditionRule(feature: "distance_mi", op: "gte", threshold: 5.0, weight: 0.8, evidenceTemplate: "across {distance_mi:.1f} miles"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Knee Joint Braking & Hip-Control Load",
                physiologicalMechanism: "Your kneecap and outer knee tissues carried extra braking compression as {evidence}. When hips tire or stride lengthens downhill, knee joint forces climb sharply.",
                differentialCheck: "Mild dull kneecap ache on stairs that clears within 24 hours points to manageable overload; outer-knee sharp pain at a repeatable mile mark suggests IT-band friction, while swelling or locking needs prompt medical care.",
                recoveryProtocol: [
                    "Do 4×45s wall-sit or shallow split-squat isometric holds plus glute-medius side-lying leg raises.",
                    "Foam roll the quads and outer hip gently—never press aggressively directly onto a painful outer knee.",
                ],
                nextSessionAdjustment: "Choose flat paths for your next 1–2 runs, cue a +5% quicker cadence with soft knees, and keep step width comfortable without crossing over.",
                redFlagWatch: "Stop running and consult a sports doctor if the knee swells, locks, gives way, or aches at rest."
            ),
            ClinicalDiagnosticRule(
                ruleId: "run_quad_eccentric_load",
                sports: ["road_run", "trail_run", "track_run", "running"],
                requiredBaseGroups: ["quad"],
                secondaryBaseGroups: ["knee", "hip_flexor"],
                asymmetrySensitive: false,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "descent_m", op: "gte", threshold: 90.0, weight: 1.4, evidenceTemplate: "handling {descent_m:.0f} m of downhill eccentric braking"),
                    TelemetryConditionRule(feature: "z4_z5_pct", op: "gte", threshold: 55.0, weight: 0.9, evidenceTemplate: "with {z4_z5_pct:.0f}% of the run in hard effort zones"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .green,
                headline: "Quadriceps Eccentric Braking Fatigue",
                physiologicalMechanism: "Your quads acted as primary shock absorbers as {evidence}. This eccentric braking creates classic 24–72 hour muscle soreness that builds stronger downhill resilience.",
                differentialCheck: "Even, two-sided heavy thigh soreness peaking tomorrow is normal adaptation; sharp one-sided thigh pain with bruising or weakness suggests a muscle strain.",
                recoveryProtocol: [
                    "Pair carbohydrates and protein within an hour, then take an easy walk or gentle spin tomorrow to flush stiffness.",
                    "Protect 7.5+ hours of sleep so muscle fiber repair completes cleanly.",
                ],
                nextSessionAdjustment: "Keep the next 48 hours flat and relaxed or swap in an easy swim while quad strength rebounds.",
                redFlagWatch: "Get evaluated if one quad feels sharply pulled, bruised, or painful during a straight-leg lift."
            ),
            ClinicalDiagnosticRule(
                ruleId: "run_hamstring_speed_load",
                sports: ["road_run", "trail_run", "track_run", "running"],
                requiredBaseGroups: ["hamstring"],
                secondaryBaseGroups: ["glute", "calf"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "is_track_run", op: "gte", threshold: 0.5, weight: 1.4, evidenceTemplate: "during fast track intervals"),
                    TelemetryConditionRule(feature: "avg_speed_mps", op: "gte", threshold: 3.1, weight: 1.0, evidenceTemplate: "at brisk average speed"),
                    TelemetryConditionRule(feature: "prior_hrv_zscore_28d", op: "lte", threshold: -0.5, weight: 0.8, evidenceTemplate: "coming off below-baseline overnight HRV"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Hamstring High-Speed Swing Load",
                physiologicalMechanism: "Your hamstrings worked hard decelerating your leg at the end of each fast stride as {evidence}. Fatigue magnifies eccentric strain on the back of the thigh.",
                differentialCheck: "Broad mid-thigh stiffness is typical post-speed soreness; a sudden grab during a rep or focal pain right under the sit-bone warrants extra caution.",
                recoveryProtocol: [
                    "Perform long-lever isometric glute-bridge holds (3×35s) and skip aggressive passive toe-touch stretching if sore near the sit-bone.",
                    "Keep moving gently with walking or easy swimming over the next 48 hours.",
                ],
                nextSessionAdjustment: "Hold off on track intervals and steep sprints for 5 days; keep runs easy and flat with a slightly shorter stride.",
                redFlagWatch: "Stop running if you felt a sudden sharp pull mid-stride, notice bruising, or feel radiating nerve tingling down the leg."
            ),
            ClinicalDiagnosticRule(
                ruleId: "run_glute_hip_stability",
                sports: ["road_run", "trail_run", "track_run", "running"],
                requiredBaseGroups: ["glute"],
                secondaryBaseGroups: ["lower_back", "knee"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "ascent_m", op: "gte", threshold: 100.0, weight: 1.2, evidenceTemplate: "driving up {ascent_m:.0f} m of climbs"),
                    TelemetryConditionRule(feature: "long_break_count_gt30s", op: "gte", threshold: 2.0, weight: 0.8, evidenceTemplate: "across {long_break_count_gt30s:.0f} stop-start accelerations"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .green,
                headline: "Glute & Hip Stabilizer Fatigue",
                physiologicalMechanism: "Your glutes carried heavy hip-drive and pelvic-stabilizing work as {evidence}. Mild post-climb ache is common as deep hip stabilizers guard against fatigue.",
                differentialCheck: "Diffuse buttock tightness reflects healthy hip recruitment; focal tenderness over the outer hip bone when lying on your side or radiating leg tingling needs careful unloading.",
                recoveryProtocol: [
                    "Do single-leg glute bridges and gentle figure-4 hip mobility without forcing deep pain.",
                    "Avoid sitting cross-legged if the outer hip feels tender.",
                ],
                nextSessionAdjustment: "Stay on flat terrain for your next easy run and cue tall posture with level hips.",
                redFlagWatch: "Seek evaluation if pain shoots down the back of the leg or causes numbness or foot weakness."
            ),
            ClinicalDiagnosticRule(
                ruleId: "run_hip_flexor_groin",
                sports: ["road_run", "trail_run", "track_run", "running"],
                requiredBaseGroups: ["hip_flexor"],
                secondaryBaseGroups: ["quad", "core"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "step_len_m", op: "gte", threshold: 1.22, weight: 1.0, evidenceTemplate: "with longer stride reach ({step_len_m:.2f} m)"),
                    TelemetryConditionRule(feature: "ascent_m", op: "gte", threshold: 100.0, weight: 0.9, evidenceTemplate: "on {ascent_m:.0f} m of uphill drive"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Hip Flexor & Groin Stride Load",
                physiologicalMechanism: "Repeated knee drive and stride extension taxed your anterior hip and groin as {evidence}.",
                differentialCheck: "Superficial front-of-hip tightness that warms up points to flexor fatigue; deep groin ache on weight-bearing or hopping requires ruling out a high-risk hip bone-stress injury.",
                recoveryProtocol: [
                    "Use gentle isometric hip-flexor and adductor squeezes rather than aggressive end-range lunging.",
                    "Swap impact for swimming if walking feels asymmetrical.",
                ],
                nextSessionAdjustment: "Shorten stride length with a quicker cadence and defer fast track or hill repeats until the front hip feels completely quiet.",
                redFlagWatch: "STOP ALL RUNNING IMMEDIATELY and consult a sports physician if you have deep groin pain with weight-bearing, limping, night ache, or pain on a gentle single-leg hop."
            ),
            ClinicalDiagnosticRule(
                ruleId: "run_ankle_foot_impact",
                sports: ["road_run", "trail_run", "track_run", "running"],
                requiredBaseGroups: ["ankle_foot"],
                secondaryBaseGroups: ["calf", "achilles", "shin"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "is_trail_run", op: "gte", threshold: 0.5, weight: 1.2, evidenceTemplate: "stabilizing over uneven trail terrain"),
                    TelemetryConditionRule(feature: "distance_mi", op: "gte", threshold: 5.0, weight: 0.9, evidenceTemplate: "over {distance_mi:.1f} miles of impact"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Ankle & Foot Stabilization Load",
                physiologicalMechanism: "Your ankle stabilizers and intrinsic foot muscles absorbed repeated lateral and impact forces while {evidence}.",
                differentialCheck: "General foot fatigue that eases overnight is benign; pinpoint tenderness on the top-middle midfoot or outer foot border is a high-risk bone-stress zone.",
                recoveryProtocol: [
                    "Do gentle ankle circles, towel toe scrunches, and check shoe lace pressure over the top of the foot.",
                    "Rotate cushioned shoes before your next run.",
                ],
                nextSessionAdjustment: "Pick smooth flat paths or swim for 48 hours while foot soreness clears.",
                redFlagWatch: "Stop running immediately and get examined if you have pinpoint tenderness on top of the midfoot or outer edge of the foot, swelling, or pain hopping."
            ),
            ClinicalDiagnosticRule(
                ruleId: "run_lower_back_posture",
                sports: ["road_run", "trail_run", "track_run", "running"],
                requiredBaseGroups: ["lower_back"],
                secondaryBaseGroups: ["glute", "core"],
                asymmetrySensitive: false,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "duration_min", op: "gte", threshold: 45.0, weight: 1.0, evidenceTemplate: "over {duration_min:.0f} minutes on your feet"),
                    TelemetryConditionRule(feature: "ascent_m", op: "gte", threshold: 100.0, weight: 0.9, evidenceTemplate: "with {ascent_m:.0f} m of climbs"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Lower-Back Postural Fatigue",
                physiologicalMechanism: "Core endurance faded late in the session as {evidence}, shifting extra stabilization and shock absorption onto your lower back.",
                differentialCheck: "Broad muscular stiffness that loosens with light walking is typical postural fatigue; sharp one-sided extension pain or leg numbness needs medical review.",
                recoveryProtocol: [
                    "Do gentle cat-camel mobility plus brief dead-bug and side-plank core activation.",
                    "Take a 10-minute relaxed walk rather than prolonged slumped sitting.",
                ],
                nextSessionAdjustment: "Keep your next run shorter with a +5% quicker cadence to trim vertical shock reaching your lower spine.",
                redFlagWatch: "Seek medical care for radiating leg pain, numbness, tingling, or progressive weakness."
            ),
            // SWIMMING RULES
            ClinicalDiagnosticRule(
                ruleId: "swim_front_shoulder_impingement",
                sports: ["open_water_swim", "pool_swim", "swimming"],
                requiredBaseGroups: ["front_shoulder"],
                secondaryBaseGroups: ["chest", "rear_shoulder"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "duration_min", op: "gte", threshold: 35.0, weight: 1.2, evidenceTemplate: "over {duration_min:.0f} continuous minutes without wall rests"),
                    TelemetryConditionRule(feature: "dps_m_per_cycle", op: "lte", threshold: 2.05, weight: 1.0, evidenceTemplate: "with shorter distance per stroke ({dps_m_per_cycle:.2f} m)"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Front Shoulder Catch & Swimmer's Load",
                physiologicalMechanism: "Continuous overhead catch revolutions stressed the front shoulder tendons as {evidence}. Midline hand crossover or tired shoulder blades narrow the joint space.",
                differentialCheck: "Mild front-deltoid tiredness clearing within 24 hours is routine workload; a painful arc lifting your arm sideways or night pain lying on that shoulder indicates tendon irritation.",
                recoveryProtocol: [
                    "Perform gentle isometric external-rotation holds at your side (4×30s) and open your chest with a light doorway stretch.",
                    "Avoid hand paddles and pull buoys until the shoulder feels completely clear.",
                ],
                nextSessionAdjustment: "Trim your next swim by 30%, enter your hands wide in line with your shoulders (no crossover), and roll your torso smoothly on every stroke.",
                redFlagWatch: "Rest from swimming and see a sports doctor if pain wakes you at night, catches when lifting overhead, or lasts past 48 hours."
            ),
            ClinicalDiagnosticRule(
                ruleId: "swim_rear_shoulder_cuff",
                sports: ["open_water_swim", "pool_swim", "swimming"],
                requiredBaseGroups: ["rear_shoulder"],
                secondaryBaseGroups: ["lat_mid_back", "neck_traps"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "duration_min", op: "gte", threshold: 30.0, weight: 1.1, evidenceTemplate: "across {duration_min:.0f} minutes of continuous open-water strokes"),
                    TelemetryConditionRule(feature: "water_temp_c", op: "lte", threshold: 15.5, weight: 0.9, evidenceTemplate: "in chilly {water_temp_c:.1f}°C water"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Rear Shoulder Cuff & Scapular Endurance Fatigue",
                physiologicalMechanism: "Your posterior rotator cuff and shoulder-blade stabilizers worked nonstop to control arm recovery as {evidence}.",
                differentialCheck: "Even upper-back fatigue is common after long swims; deep sharp pinching in the back of the shoulder during the catch warrants unloading.",
                recoveryProtocol: [
                    "Foam roll your upper back into gentle extension and do light band external rotations plus scapular wall slides.",
                    "Warm up thoroughly with a hot shower after cold water to restore blood flow.",
                ],
                nextSessionAdjustment: "Lower stroke tempo slightly, take brief floating resets during open-water swims, and avoid swimming fatigued right after long aero rides.",
                redFlagWatch: "Stop swimming overhead if you feel sharp deep posterior pinching or weakness rotating your arm outward."
            ),
            ClinicalDiagnosticRule(
                ruleId: "swim_neck_traps_sighting",
                sports: ["open_water_swim", "pool_swim", "swimming"],
                requiredBaseGroups: ["neck_traps"],
                secondaryBaseGroups: ["rear_shoulder"],
                asymmetrySensitive: false,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "is_open_water", op: "gte", threshold: 0.5, weight: 1.2, evidenceTemplate: "with open-water sighting and wave chop"),
                    TelemetryConditionRule(feature: "water_temp_c", op: "lte", threshold: 15.5, weight: 0.9, evidenceTemplate: "in {water_temp_c:.1f}°C cold water"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .green,
                headline: "Neck & Upper-Trap Sighting Tension",
                physiologicalMechanism: "Repeated head-lifting to sight buoys and cold-water shoulder shrugging loaded your neck and upper traps as {evidence}.",
                differentialCheck: "Stiffness on your breathing side points to rotation strain; electric tingling into the shoulder or fingers signals nerve irritation.",
                recoveryProtocol: [
                    "Warm the upper traps post-swim, then do gentle chin-tuck neck activations and slow shoulder drops.",
                    "Check wetsuit collar fit to make sure it isn't pulling across the neck.",
                ],
                nextSessionAdjustment: "Practice bilateral breathing or switch sides by buoy leg, rotating your whole torso instead of whipping your neck.",
                redFlagWatch: "Get checked promptly if neck pain radiates numbness or tingling down an arm or triggers persistent dizziness."
            ),
            ClinicalDiagnosticRule(
                ruleId: "swim_cold_calf_cramp",
                sports: ["open_water_swim", "pool_swim", "swimming"],
                requiredBaseGroups: ["calf"],
                secondaryBaseGroups: ["ankle_foot"],
                asymmetrySensitive: false,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "water_temp_c", op: "lte", threshold: 15.5, weight: 1.4, evidenceTemplate: "in cold {water_temp_c:.1f}°C water"),
                    TelemetryConditionRule(feature: "duration_min", op: "gte", threshold: 25.0, weight: 0.8, evidenceTemplate: "over {duration_min:.0f} minutes of flutter kicking"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .green,
                headline: "Cold-Water Calf Cramp & Kick Tightness",
                physiologicalMechanism: "Cold-water circulation narrowing plus pointed-toe kicking lowered your calf cramp threshold as {evidence}.",
                differentialCheck: "A sudden spasm that eases once warm is classic cold-water cramping; lingering swelling or warmth hours later warrants evaluation.",
                recoveryProtocol: [
                    "Rewarm quickly after exit, gently stretch the calf into dorsiflexion, and replenish fluids with electrolytes.",
                ],
                nextSessionAdjustment: "Keep ankles relaxed instead of rigidly pointed during cold entry, and ease up on kicking hard right after heavy running days.",
                redFlagWatch: "Seek evaluation if focal calf swelling, warmth, or sharp walking pain persists after rewarming."
            ),
            ClinicalDiagnosticRule(
                ruleId: "swim_lat_mid_back_pull",
                sports: ["open_water_swim", "pool_swim", "swimming"],
                requiredBaseGroups: ["lat_mid_back"],
                secondaryBaseGroups: ["rear_shoulder", "back_arm"],
                asymmetrySensitive: false,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "duration_min", op: "gte", threshold: 35.0, weight: 1.1, evidenceTemplate: "over {duration_min:.0f} minutes of sustained pulling"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .green,
                headline: "Lat & Mid-Back Propulsion Workload",
                physiologicalMechanism: "Your lats delivered the primary pull-through power as {evidence}, producing healthy muscular fatigue across the mid-back.",
                differentialCheck: "Broad two-sided lat soreness is productive swim adaptation; sharp rib or armpit pain during deep breaths calls for rest.",
                recoveryProtocol: [
                    "Roll the lats gently, stretch overhead in child's pose, and fuel well for recovery.",
                ],
                nextSessionAdjustment: "Keep your next swim smooth and hip-driven so torso rotation shares the pull evenly.",
                redFlagWatch: "Pause overhead pulling if sharp focal armpit or rib pain limits deep breathing."
            ),
            // CYCLING RULES
            ClinicalDiagnosticRule(
                ruleId: "bike_knee_climbing_torque",
                sports: ["road_cycling", "gravel_cycling", "indoor_cycling", "cycling"],
                requiredBaseGroups: ["knee"],
                secondaryBaseGroups: ["quad", "hamstring"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "ascent_m", op: "gte", threshold: 400.0, weight: 1.4, evidenceTemplate: "grinding up {ascent_m:.0f} m of climbing"),
                    TelemetryConditionRule(feature: "duration_min", op: "gte", threshold: 100.0, weight: 1.0, evidenceTemplate: "across {duration_min:.0f} minutes in the saddle"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Cycling Knee Torque & Saddle-Height Check",
                physiologicalMechanism: "Sustained climbing pedal torque compressed the knee joint as {evidence}. Low-cadence grinding, a slightly low saddle (front knee), or a high saddle (outer/back knee) amplifies joint stress.",
                differentialCheck: "Front-of-knee ache points to heavy gears or a saddle slightly too low/forward; outer or back-of-knee pulling points to a saddle slightly too high or tight cleat float.",
                recoveryProtocol: [
                    "If front knee: test raising the saddle 2–3 mm (only one small change at a time) and spin easier gears. If outer/back knee: lower 2–3 mm and verify comfortable cleat float.",
                    "Do gentle quad and hip-stabilizer holds while letting knee irritation settle.",
                ],
                nextSessionAdjustment: "Take a short flat high-cadence spin (85–90 rpm, <=60 min) to test comfort before returning to long hills.",
                redFlagWatch: "Avoid hard climbing and get evaluated if the knee swells, locks, or hurts walking downstairs for more than 24 hours."
            ),
            ClinicalDiagnosticRule(
                ruleId: "bike_lower_back_flexion",
                sports: ["road_cycling", "gravel_cycling", "indoor_cycling", "cycling"],
                requiredBaseGroups: ["lower_back"],
                secondaryBaseGroups: ["glute", "hamstring"],
                asymmetrySensitive: false,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "duration_min", op: "gte", threshold: 105.0, weight: 1.3, evidenceTemplate: "holding a riding posture for {duration_min:.0f} minutes"),
                    TelemetryConditionRule(feature: "ascent_m", op: "gte", threshold: 450.0, weight: 1.1, evidenceTemplate: "with {ascent_m:.0f} m of seated climbing"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Cycling Lumbar Flexion & Climbing Load",
                physiologicalMechanism: "Extended forward posture and seated climbing torque fatigued your deep spinal stabilizers as {evidence}.",
                differentialCheck: "Broad lower-back stiffness that eases within 24 hours off the bike reflects posture load; sharp pain shooting into the glute or leg needs medical review.",
                recoveryProtocol: [
                    "Do gentle spinal extension mobility, hip-flexor opening, and core bracing (bird-dogs and side planks).",
                    "Check saddle tilt (level to -1 degree) and consider raising handlebars 5 mm if reach feels stretched.",
                ],
                nextSessionAdjustment: "Stand briefly out of the saddle every 5–8 minutes on climbs and cap your next ride under 90 minutes.",
                redFlagWatch: "Get assessed promptly for radiating leg numbness, tingling, or persistent pain past 72 hours."
            ),
            ClinicalDiagnosticRule(
                ruleId: "bike_quad_climbing_glycogen",
                sports: ["road_cycling", "gravel_cycling", "indoor_cycling", "cycling"],
                requiredBaseGroups: ["quad"],
                secondaryBaseGroups: ["glute", "hamstring"],
                asymmetrySensitive: false,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "ascent_m", op: "gte", threshold: 450.0, weight: 1.3, evidenceTemplate: "climbing {ascent_m:.0f} m"),
                    TelemetryConditionRule(feature: "duration_min", op: "gte", threshold: 100.0, weight: 1.0, evidenceTemplate: "over {duration_min:.0f} minutes"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .green,
                headline: "Climbing Quad Fuel & Muscular Load",
                physiologicalMechanism: "Sustained hill torque drained muscle fuel and loaded your quads heavily while {evidence}. This is classic endurance ride fatigue that also raises tonight's recovery demand.",
                differentialCheck: "Even two-sided heavy legs peaking over 24–48 hours is normal endurance adaptation; focal one-sided tearing pain warrants rest.",
                recoveryProtocol: [
                    "Refuel generously with carbohydrates and protein tonight and protect 7.5+ hours of sleep.",
                    "A relaxed 20-minute walk or easy spin tomorrow speeds stiffness clearance.",
                ],
                nextSessionAdjustment: "Give legs 48 hours before another hard climb or fast run, and fuel 60–90 g carbs per hour on rides past 90 minutes.",
                redFlagWatch: "Pause training if one thigh develops sharp focal swelling or pain on light walking."
            ),
            ClinicalDiagnosticRule(
                ruleId: "bike_neck_traps_aero",
                sports: ["road_cycling", "gravel_cycling", "indoor_cycling", "cycling"],
                requiredBaseGroups: ["neck_traps"],
                secondaryBaseGroups: ["front_arm", "rear_shoulder"],
                asymmetrySensitive: false,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "duration_min", op: "gte", threshold: 100.0, weight: 1.2, evidenceTemplate: "across {duration_min:.0f} minutes looking up the road"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .green,
                headline: "Cycling Neck & Upper-Trap Posture Tension",
                physiologicalMechanism: "Holding your head up over the handlebars for extended stretches loaded your neck and upper traps while {evidence}.",
                differentialCheck: "Dull upper-shoulder tightness eases with heat and mobility; tingling into the fingers signals nerve irritation.",
                recoveryProtocol: [
                    "Roll upper-back extension, perform chin tucks, and drop shoulders away from your ears.",
                    "Check if raising handlebar stack 5–10 mm or adjusting helmet brow clearance reduces upward neck tilt.",
                ],
                nextSessionAdjustment: "Rotate hand positions every 10 minutes and shrug shoulders loose on flat stretches.",
                redFlagWatch: "Seek medical evaluation if neck pain radiates tingling into the arms or hands."
            ),
            ClinicalDiagnosticRule(
                ruleId: "bike_arm_wrist_pressure",
                sports: ["road_cycling", "gravel_cycling", "indoor_cycling", "cycling"],
                requiredBaseGroups: ["front_arm"],
                secondaryBaseGroups: ["back_arm", "front_shoulder"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "duration_min", op: "gte", threshold: 95.0, weight: 1.2, evidenceTemplate: "over {duration_min:.0f} minutes of bar pressure and road vibration"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Handlebar Weight & Wrist Nerve Pressure",
                physiologicalMechanism: "Excess upper-body weight and road buzz loaded your forearms and wrists as {evidence}.",
                differentialCheck: "Mild forearm tiredness clears quickly; numbness or tingling in the pinky/ring fingers or thumb lasting beyond the ride points to nerve compression.",
                recoveryProtocol: [
                    "Keep wrists neutral, use padded gloves or thicker bar tape, and check saddle tilt so you aren't sliding forward onto your hands.",
                ],
                nextSessionAdjustment: "Ride with softly bent elbows, engage your core to lighten your grip, and shift hand positions every 5–10 minutes.",
                redFlagWatch: "Stop handlebar pressure and see a clinician if finger numbness, tingling, or grip weakness persists past 24 hours."
            ),
            ClinicalDiagnosticRule(
                ruleId: "bike_calf_achilles_ankling",
                sports: ["road_cycling", "gravel_cycling", "indoor_cycling", "cycling"],
                requiredBaseGroups: ["achilles"],
                secondaryBaseGroups: ["calf"],
                asymmetrySensitive: true,
                telemetryConditions: [
                    TelemetryConditionRule(feature: "ascent_m", op: "gte", threshold: 400.0, weight: 1.2, evidenceTemplate: "during {ascent_m:.0f} m of climbing torque"),
                ],
                severityEscalationOnSharp: true,
                baseRiskTier: .amber,
                headline: "Cycling Achilles & Cleat-Leverage Load",
                physiologicalMechanism: "Heel dropping or toe-pointing under heavy climbing torque stressed your Achilles tendon as {evidence}.",
                differentialCheck: "Mild tightness settling within 24 hours responds to cleat setup tweaks; lingering morning tendon stiffness warrants backing off impact.",
                recoveryProtocol: [
                    "Slide cleats 3–5 mm rearward toward the arch to shorten the lever arm on your calf and Achilles.",
                    "Do calm flat-floor isometric calf holds today.",
                ],
                nextSessionAdjustment: "Spin a lighter gear with a steady level foot on climbs and avoid pairing steep rides directly with track sprints.",
                redFlagWatch: "Back off hard loading if Achilles morning stiffness exceeds 24 hours or worsens across rides."
            ),
        ]
    }
}
