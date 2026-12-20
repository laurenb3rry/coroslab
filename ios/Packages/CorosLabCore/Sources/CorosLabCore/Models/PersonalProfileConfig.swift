import Foundation
import os

// MARK: - PersonalProfileConfig (Anonymized Defaults + Gitignored Local Override)

/// Holds personalized baseline numbers, archive summary stats, and regional/trip labels.
///
/// Tracked source code ships with clean generic defaults (`PersonalProfileConfig.genericDefaults`).
/// On the owner's local machine, a gitignored `personal_profile.local.json` file is optionally
/// bundled at build time and loaded at app launch via `PersonalProfileStore.loadFromBundle(.main)`
/// so personal stats, trip names, and crash anecdotes never appear in public source control.
public struct PersonalProfileConfig: Codable, Sendable, Equatable {
    // Archive & Sync Metadata
    public var archiveMonths: Double
    public var archiveSpanLabel: String
    public var archiveSpanLowercase: String
    public var seedCutoffBioDate: String
    public var minimumSeedWorkouts: Int
    public var minimumSeedGoldNights: Int

    // Personal Sleep & Recovery Baselines
    public var medianFloorBpm: Double
    public var medianHrvMs: Double
    public var below50PctFallback: Double
    public var hrvSwingNormalMs: Double
    public var hrvFreezePctDrop: Int
    public var peakRestedBasePct: Double
    public var peakRestedCalmPct: Double
    public var peakRestedMultiplier: Double
    public var sundayWiredPct: Int
    public var wiredCrashPct: Int
    public var eveningLightCancelPct: Int
    public var shortNightDeepKeepPct: Int
    public var shortNightRemCutPct: Int
    public var mondayFloorFallback: Double
    public var mondayHrvFallback: Double
    public var multiSportWeeklyHrvMs: Int

    // Running, Swim, Cycling & Track Baselines
    public var runTrackCadenceSpm: Double
    public var runRoadCadenceFallbackSpm: Double
    public var runGroundTimeDropMs: Int
    public var runHrDropBpmPerMo: Double
    public var runBounceBaseline: Double
    public var runReboundHrvMs: Double
    public var runHardPctLabel: Int
    public var swimEasyPctLabel: Int
    public var bikeEasyPctLabel: Int
    public var swimEffGainPctPerMo: Double
    public var swimHrStartBpm: Int
    public var swimHrEndBpm: Int
    public var swimDurStartMin: Int
    public var swimDurEndMin: Int
    public var swimClockAdvanceMinRange: String
    public var swimClockAdvanceMidMin: Int
    public var cyclingHillsName: String
    public var cyclingRegionShort: String
    public var cyclingHrBaselineBpm: Double
    public var cyclingClimbHrDropBpm: Int
    public var cyclingAvgDurationLabel: String
    public var cyclingAvgLoad: Int
    public var cyclingHardRedlineLoad: Int
    public var cyclingOver50Pct: Int
    public var trackFadeEarlyPct: Double
    public var trackFadeLatePct: Double
    public var trackFadeRestedPct: Double
    public var trackFadeCrashPct: Double

    // Crash & Trip Narrative Overrides (kept empty in public defaults)
    public var defaultSelectedCrashId: String?
    public var travelExamplesNoCrash: String
    public var travelExamplesWestward: String
    public var hrvFreezeCatchExamples: String
    public var hrvFreezeCatchShort: String
    public var coolingStallExamples: String
    public var coolingStallDossierExamples: String
    public var archiveCrashSummaryNote: String
    public var destinationDisplayAliases: [String: String]
    public var crashEpisodeStories: [String: String]

    // v10 Personal Twin & Body Review Eligibility Config
    public var athleteDisplayName: String
    public var athleteExpertTitle: String
    public var bodyReviewCutoffDate: String
    public var bodyReviewEnableMostRecentRun: Bool
    public var bodyReviewExtraWorkoutIds: [String]

    public init(
        archiveMonths: Double,
        archiveSpanLabel: String,
        archiveSpanLowercase: String,
        seedCutoffBioDate: String,
        minimumSeedWorkouts: Int,
        minimumSeedGoldNights: Int,
        medianFloorBpm: Double,
        medianHrvMs: Double,
        below50PctFallback: Double,
        hrvSwingNormalMs: Double,
        hrvFreezePctDrop: Int,
        peakRestedBasePct: Double,
        peakRestedCalmPct: Double,
        peakRestedMultiplier: Double,
        sundayWiredPct: Int,
        wiredCrashPct: Int,
        eveningLightCancelPct: Int,
        shortNightDeepKeepPct: Int,
        shortNightRemCutPct: Int,
        mondayFloorFallback: Double,
        mondayHrvFallback: Double,
        multiSportWeeklyHrvMs: Int,
        runTrackCadenceSpm: Double,
        runRoadCadenceFallbackSpm: Double,
        runGroundTimeDropMs: Int,
        runHrDropBpmPerMo: Double,
        runBounceBaseline: Double,
        runReboundHrvMs: Double,
        runHardPctLabel: Int,
        swimEasyPctLabel: Int,
        bikeEasyPctLabel: Int,
        swimEffGainPctPerMo: Double,
        swimHrStartBpm: Int,
        swimHrEndBpm: Int,
        swimDurStartMin: Int,
        swimDurEndMin: Int,
        swimClockAdvanceMinRange: String,
        swimClockAdvanceMidMin: Int,
        cyclingHillsName: String,
        cyclingRegionShort: String,
        cyclingHrBaselineBpm: Double,
        cyclingClimbHrDropBpm: Int,
        cyclingAvgDurationLabel: String,
        cyclingAvgLoad: Int,
        cyclingHardRedlineLoad: Int,
        cyclingOver50Pct: Int,
        trackFadeEarlyPct: Double,
        trackFadeLatePct: Double,
        trackFadeRestedPct: Double,
        trackFadeCrashPct: Double,
        defaultSelectedCrashId: String?,
        travelExamplesNoCrash: String,
        travelExamplesWestward: String,
        hrvFreezeCatchExamples: String,
        hrvFreezeCatchShort: String,
        coolingStallExamples: String,
        coolingStallDossierExamples: String,
        archiveCrashSummaryNote: String,
        destinationDisplayAliases: [String: String],
        crashEpisodeStories: [String: String],
        athleteDisplayName: String = "Athlete",
        athleteExpertTitle: String = "ATHLETE TWIN",
        bodyReviewCutoffDate: String = "2026-12-20",
        bodyReviewEnableMostRecentRun: Bool = true,
        bodyReviewExtraWorkoutIds: [String] = []
    ) {
        self.archiveMonths = archiveMonths
        self.archiveSpanLabel = archiveSpanLabel
        self.archiveSpanLowercase = archiveSpanLowercase
        self.seedCutoffBioDate = seedCutoffBioDate
        self.minimumSeedWorkouts = minimumSeedWorkouts
        self.minimumSeedGoldNights = minimumSeedGoldNights
        self.medianFloorBpm = medianFloorBpm
        self.medianHrvMs = medianHrvMs
        self.below50PctFallback = below50PctFallback
        self.hrvSwingNormalMs = hrvSwingNormalMs
        self.hrvFreezePctDrop = hrvFreezePctDrop
        self.peakRestedBasePct = peakRestedBasePct
        self.peakRestedCalmPct = peakRestedCalmPct
        self.peakRestedMultiplier = peakRestedMultiplier
        self.sundayWiredPct = sundayWiredPct
        self.wiredCrashPct = wiredCrashPct
        self.eveningLightCancelPct = eveningLightCancelPct
        self.shortNightDeepKeepPct = shortNightDeepKeepPct
        self.shortNightRemCutPct = shortNightRemCutPct
        self.mondayFloorFallback = mondayFloorFallback
        self.mondayHrvFallback = mondayHrvFallback
        self.multiSportWeeklyHrvMs = multiSportWeeklyHrvMs
        self.runTrackCadenceSpm = runTrackCadenceSpm
        self.runRoadCadenceFallbackSpm = runRoadCadenceFallbackSpm
        self.runGroundTimeDropMs = runGroundTimeDropMs
        self.runHrDropBpmPerMo = runHrDropBpmPerMo
        self.runBounceBaseline = runBounceBaseline
        self.runReboundHrvMs = runReboundHrvMs
        self.runHardPctLabel = runHardPctLabel
        self.swimEasyPctLabel = swimEasyPctLabel
        self.bikeEasyPctLabel = bikeEasyPctLabel
        self.swimEffGainPctPerMo = swimEffGainPctPerMo
        self.swimHrStartBpm = swimHrStartBpm
        self.swimHrEndBpm = swimHrEndBpm
        self.swimDurStartMin = swimDurStartMin
        self.swimDurEndMin = swimDurEndMin
        self.swimClockAdvanceMinRange = swimClockAdvanceMinRange
        self.swimClockAdvanceMidMin = swimClockAdvanceMidMin
        self.cyclingHillsName = cyclingHillsName
        self.cyclingRegionShort = cyclingRegionShort
        self.cyclingHrBaselineBpm = cyclingHrBaselineBpm
        self.cyclingClimbHrDropBpm = cyclingClimbHrDropBpm
        self.cyclingAvgDurationLabel = cyclingAvgDurationLabel
        self.cyclingAvgLoad = cyclingAvgLoad
        self.cyclingHardRedlineLoad = cyclingHardRedlineLoad
        self.cyclingOver50Pct = cyclingOver50Pct
        self.trackFadeEarlyPct = trackFadeEarlyPct
        self.trackFadeLatePct = trackFadeLatePct
        self.trackFadeRestedPct = trackFadeRestedPct
        self.trackFadeCrashPct = trackFadeCrashPct
        self.defaultSelectedCrashId = defaultSelectedCrashId
        self.travelExamplesNoCrash = travelExamplesNoCrash
        self.travelExamplesWestward = travelExamplesWestward
        self.hrvFreezeCatchExamples = hrvFreezeCatchExamples
        self.hrvFreezeCatchShort = hrvFreezeCatchShort
        self.coolingStallExamples = coolingStallExamples
        self.coolingStallDossierExamples = coolingStallDossierExamples
        self.archiveCrashSummaryNote = archiveCrashSummaryNote
        self.destinationDisplayAliases = destinationDisplayAliases
        self.crashEpisodeStories = crashEpisodeStories
        self.athleteDisplayName = athleteDisplayName
        self.athleteExpertTitle = athleteExpertTitle
        self.bodyReviewCutoffDate = bodyReviewCutoffDate
        self.bodyReviewEnableMostRecentRun = bodyReviewEnableMostRecentRun
        self.bodyReviewExtraWorkoutIds = bodyReviewExtraWorkoutIds
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = PersonalProfileConfig.genericDefaults
        self.archiveMonths = try c.decodeIfPresent(Double.self, forKey: .archiveMonths) ?? d.archiveMonths
        self.archiveSpanLabel = try c.decodeIfPresent(String.self, forKey: .archiveSpanLabel) ?? d.archiveSpanLabel
        self.archiveSpanLowercase = try c.decodeIfPresent(String.self, forKey: .archiveSpanLowercase) ?? d.archiveSpanLowercase
        self.seedCutoffBioDate = try c.decodeIfPresent(String.self, forKey: .seedCutoffBioDate) ?? d.seedCutoffBioDate
        self.minimumSeedWorkouts = try c.decodeIfPresent(Int.self, forKey: .minimumSeedWorkouts) ?? d.minimumSeedWorkouts
        self.minimumSeedGoldNights = try c.decodeIfPresent(Int.self, forKey: .minimumSeedGoldNights) ?? d.minimumSeedGoldNights
        self.medianFloorBpm = try c.decodeIfPresent(Double.self, forKey: .medianFloorBpm) ?? d.medianFloorBpm
        self.medianHrvMs = try c.decodeIfPresent(Double.self, forKey: .medianHrvMs) ?? d.medianHrvMs
        self.below50PctFallback = try c.decodeIfPresent(Double.self, forKey: .below50PctFallback) ?? d.below50PctFallback
        self.hrvSwingNormalMs = try c.decodeIfPresent(Double.self, forKey: .hrvSwingNormalMs) ?? d.hrvSwingNormalMs
        self.hrvFreezePctDrop = try c.decodeIfPresent(Int.self, forKey: .hrvFreezePctDrop) ?? d.hrvFreezePctDrop
        self.peakRestedBasePct = try c.decodeIfPresent(Double.self, forKey: .peakRestedBasePct) ?? d.peakRestedBasePct
        self.peakRestedCalmPct = try c.decodeIfPresent(Double.self, forKey: .peakRestedCalmPct) ?? d.peakRestedCalmPct
        self.peakRestedMultiplier = try c.decodeIfPresent(Double.self, forKey: .peakRestedMultiplier) ?? d.peakRestedMultiplier
        self.sundayWiredPct = try c.decodeIfPresent(Int.self, forKey: .sundayWiredPct) ?? d.sundayWiredPct
        self.wiredCrashPct = try c.decodeIfPresent(Int.self, forKey: .wiredCrashPct) ?? d.wiredCrashPct
        self.eveningLightCancelPct = try c.decodeIfPresent(Int.self, forKey: .eveningLightCancelPct) ?? d.eveningLightCancelPct
        self.shortNightDeepKeepPct = try c.decodeIfPresent(Int.self, forKey: .shortNightDeepKeepPct) ?? d.shortNightDeepKeepPct
        self.shortNightRemCutPct = try c.decodeIfPresent(Int.self, forKey: .shortNightRemCutPct) ?? d.shortNightRemCutPct
        self.mondayFloorFallback = try c.decodeIfPresent(Double.self, forKey: .mondayFloorFallback) ?? d.mondayFloorFallback
        self.mondayHrvFallback = try c.decodeIfPresent(Double.self, forKey: .mondayHrvFallback) ?? d.mondayHrvFallback
        self.multiSportWeeklyHrvMs = try c.decodeIfPresent(Int.self, forKey: .multiSportWeeklyHrvMs) ?? d.multiSportWeeklyHrvMs
        self.runTrackCadenceSpm = try c.decodeIfPresent(Double.self, forKey: .runTrackCadenceSpm) ?? d.runTrackCadenceSpm
        self.runRoadCadenceFallbackSpm = try c.decodeIfPresent(Double.self, forKey: .runRoadCadenceFallbackSpm) ?? d.runRoadCadenceFallbackSpm
        self.runGroundTimeDropMs = try c.decodeIfPresent(Int.self, forKey: .runGroundTimeDropMs) ?? d.runGroundTimeDropMs
        self.runHrDropBpmPerMo = try c.decodeIfPresent(Double.self, forKey: .runHrDropBpmPerMo) ?? d.runHrDropBpmPerMo
        self.runBounceBaseline = try c.decodeIfPresent(Double.self, forKey: .runBounceBaseline) ?? d.runBounceBaseline
        self.runReboundHrvMs = try c.decodeIfPresent(Double.self, forKey: .runReboundHrvMs) ?? d.runReboundHrvMs
        self.runHardPctLabel = try c.decodeIfPresent(Int.self, forKey: .runHardPctLabel) ?? d.runHardPctLabel
        self.swimEasyPctLabel = try c.decodeIfPresent(Int.self, forKey: .swimEasyPctLabel) ?? d.swimEasyPctLabel
        self.bikeEasyPctLabel = try c.decodeIfPresent(Int.self, forKey: .bikeEasyPctLabel) ?? d.bikeEasyPctLabel
        self.swimEffGainPctPerMo = try c.decodeIfPresent(Double.self, forKey: .swimEffGainPctPerMo) ?? d.swimEffGainPctPerMo
        self.swimHrStartBpm = try c.decodeIfPresent(Int.self, forKey: .swimHrStartBpm) ?? d.swimHrStartBpm
        self.swimHrEndBpm = try c.decodeIfPresent(Int.self, forKey: .swimHrEndBpm) ?? d.swimHrEndBpm
        self.swimDurStartMin = try c.decodeIfPresent(Int.self, forKey: .swimDurStartMin) ?? d.swimDurStartMin
        self.swimDurEndMin = try c.decodeIfPresent(Int.self, forKey: .swimDurEndMin) ?? d.swimDurEndMin
        self.swimClockAdvanceMinRange = try c.decodeIfPresent(String.self, forKey: .swimClockAdvanceMinRange) ?? d.swimClockAdvanceMinRange
        self.swimClockAdvanceMidMin = try c.decodeIfPresent(Int.self, forKey: .swimClockAdvanceMidMin) ?? d.swimClockAdvanceMidMin
        self.cyclingHillsName = try c.decodeIfPresent(String.self, forKey: .cyclingHillsName) ?? d.cyclingHillsName
        self.cyclingRegionShort = try c.decodeIfPresent(String.self, forKey: .cyclingRegionShort) ?? d.cyclingRegionShort
        self.cyclingHrBaselineBpm = try c.decodeIfPresent(Double.self, forKey: .cyclingHrBaselineBpm) ?? d.cyclingHrBaselineBpm
        self.cyclingClimbHrDropBpm = try c.decodeIfPresent(Int.self, forKey: .cyclingClimbHrDropBpm) ?? d.cyclingClimbHrDropBpm
        self.cyclingAvgDurationLabel = try c.decodeIfPresent(String.self, forKey: .cyclingAvgDurationLabel) ?? d.cyclingAvgDurationLabel
        self.cyclingAvgLoad = try c.decodeIfPresent(Int.self, forKey: .cyclingAvgLoad) ?? d.cyclingAvgLoad
        self.cyclingHardRedlineLoad = try c.decodeIfPresent(Int.self, forKey: .cyclingHardRedlineLoad) ?? d.cyclingHardRedlineLoad
        self.cyclingOver50Pct = try c.decodeIfPresent(Int.self, forKey: .cyclingOver50Pct) ?? d.cyclingOver50Pct
        self.trackFadeEarlyPct = try c.decodeIfPresent(Double.self, forKey: .trackFadeEarlyPct) ?? d.trackFadeEarlyPct
        self.trackFadeLatePct = try c.decodeIfPresent(Double.self, forKey: .trackFadeLatePct) ?? d.trackFadeLatePct
        self.trackFadeRestedPct = try c.decodeIfPresent(Double.self, forKey: .trackFadeRestedPct) ?? d.trackFadeRestedPct
        self.trackFadeCrashPct = try c.decodeIfPresent(Double.self, forKey: .trackFadeCrashPct) ?? d.trackFadeCrashPct
        self.defaultSelectedCrashId = try c.decodeIfPresent(String.self, forKey: .defaultSelectedCrashId)
        self.travelExamplesNoCrash = try c.decodeIfPresent(String.self, forKey: .travelExamplesNoCrash) ?? d.travelExamplesNoCrash
        self.travelExamplesWestward = try c.decodeIfPresent(String.self, forKey: .travelExamplesWestward) ?? d.travelExamplesWestward
        self.hrvFreezeCatchExamples = try c.decodeIfPresent(String.self, forKey: .hrvFreezeCatchExamples) ?? d.hrvFreezeCatchExamples
        self.hrvFreezeCatchShort = try c.decodeIfPresent(String.self, forKey: .hrvFreezeCatchShort) ?? d.hrvFreezeCatchShort
        self.coolingStallExamples = try c.decodeIfPresent(String.self, forKey: .coolingStallExamples) ?? d.coolingStallExamples
        self.coolingStallDossierExamples = try c.decodeIfPresent(String.self, forKey: .coolingStallDossierExamples) ?? d.coolingStallDossierExamples
        self.archiveCrashSummaryNote = try c.decodeIfPresent(String.self, forKey: .archiveCrashSummaryNote) ?? d.archiveCrashSummaryNote
        self.destinationDisplayAliases = try c.decodeIfPresent([String: String].self, forKey: .destinationDisplayAliases) ?? d.destinationDisplayAliases
        self.crashEpisodeStories = try c.decodeIfPresent([String: String].self, forKey: .crashEpisodeStories) ?? d.crashEpisodeStories
        self.athleteDisplayName = try c.decodeIfPresent(String.self, forKey: .athleteDisplayName) ?? d.athleteDisplayName
        self.athleteExpertTitle = try c.decodeIfPresent(String.self, forKey: .athleteExpertTitle) ?? d.athleteExpertTitle
        self.bodyReviewCutoffDate = try c.decodeIfPresent(String.self, forKey: .bodyReviewCutoffDate) ?? d.bodyReviewCutoffDate
        self.bodyReviewEnableMostRecentRun = try c.decodeIfPresent(Bool.self, forKey: .bodyReviewEnableMostRecentRun) ?? d.bodyReviewEnableMostRecentRun
        self.bodyReviewExtraWorkoutIds = try c.decodeIfPresent([String].self, forKey: .bodyReviewExtraWorkoutIds) ?? d.bodyReviewExtraWorkoutIds
    }

    public static let genericDefaults = PersonalProfileConfig(
        archiveMonths: 12.0,
        archiveSpanLabel: "ARCHIVE",
        archiveSpanLowercase: "your archive",
        seedCutoffBioDate: "2025-01-01",
        minimumSeedWorkouts: 1,
        minimumSeedGoldNights: 1,
        medianFloorBpm: 52.0,
        medianHrvMs: 75.0,
        below50PctFallback: 50.0,
        hrvSwingNormalMs: 10.0,
        hrvFreezePctDrop: 35,
        peakRestedBasePct: 10.0,
        peakRestedCalmPct: 30.0,
        peakRestedMultiplier: 3.0,
        sundayWiredPct: 20,
        wiredCrashPct: 35,
        eveningLightCancelPct: 50,
        shortNightDeepKeepPct: 85,
        shortNightRemCutPct: 80,
        mondayFloorFallback: 50.0,
        mondayHrvFallback: 80.0,
        multiSportWeeklyHrvMs: 80,
        runTrackCadenceSpm: 162.0,
        runRoadCadenceFallbackSpm: 156.0,
        runGroundTimeDropMs: 12,
        runHrDropBpmPerMo: 1.0,
        runBounceBaseline: 260.0,
        runReboundHrvMs: 2.0,
        runHardPctLabel: 60,
        swimEasyPctLabel: 95,
        bikeEasyPctLabel: 70,
        swimEffGainPctPerMo: 1.0,
        swimHrStartBpm: 120,
        swimHrEndBpm: 108,
        swimDurStartMin: 20,
        swimDurEndMin: 35,
        swimClockAdvanceMinRange: "20–25",
        swimClockAdvanceMidMin: 20,
        cyclingHillsName: "Hill Climbs",
        cyclingRegionShort: "hill",
        cyclingHrBaselineBpm: 150.0,
        cyclingClimbHrDropBpm: 10,
        cyclingAvgDurationLabel: "2h",
        cyclingAvgLoad: 160,
        cyclingHardRedlineLoad: 200,
        cyclingOver50Pct: 75,
        trackFadeEarlyPct: 5.0,
        trackFadeLatePct: 18.0,
        trackFadeRestedPct: 5.0,
        trackFadeCrashPct: 15.0,
        defaultSelectedCrashId: nil,
        travelExamplesNoCrash: "same-timezone trips",
        travelExamplesWestward: "long east-to-west trips",
        hrvFreezeCatchExamples: "major travel and home crashes",
        hrvFreezeCatchShort: "prior travel and home crashes",
        coolingStallExamples: "your biggest multi-day crashes",
        coolingStallDossierExamples: "your longest multi-day crashes",
        archiveCrashSummaryNote: "Multi-day crashes build quietly over days—watching early cooling + HRV freeze catches most of them 1–7 days ahead.",
        destinationDisplayAliases: [:],
        crashEpisodeStories: [:],
        athleteDisplayName: "Athlete",
        athleteExpertTitle: "ATHLETE TWIN",
        bodyReviewCutoffDate: "2026-12-20",
        bodyReviewEnableMostRecentRun: true,
        bodyReviewExtraWorkoutIds: []
    )

    /// Resolves a friendly destination label using local aliases when configured.
    public func friendlyDestinationTitle(for rawDestination: String, days: Int) -> String? {
        for (needle, template) in destinationDisplayAliases {
            if rawDestination.localizedCaseInsensitiveContains(needle) {
                return template.replacingOccurrences(of: "{days}", with: "\(days)")
            }
        }
        return nil
    }
}

// MARK: - Thread-Safe Runtime Profile Store

public enum PersonalProfileStore {
    private static let lock = OSAllocatedUnfairLock(initialState: PersonalProfileConfig.genericDefaults)

    public static var current: PersonalProfileConfig {
        get { lock.withLock { $0 } }
        set { lock.withLock { $0 = newValue } }
    }

    /// Loads `personal_profile.local.json` from a bundle if present; silently keeps defaults otherwise.
    @discardableResult
    public static func loadFromBundle(_ bundle: Bundle = .main, resourceName: String = "personal_profile.local") -> Bool {
        guard let url = bundle.url(forResource: resourceName, withExtension: "json") else {
            return false
        }
        return load(from: url)
    }

    /// Loads a `PersonalProfileConfig` JSON file from disk if present and valid.
    @discardableResult
    public static func load(from url: URL) -> Bool {
        guard FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(PersonalProfileConfig.self, from: data) else {
            return false
        }
        current = decoded
        return true
    }

    public static func resetToGenericDefaults() {
        current = .genericDefaults
    }
}
