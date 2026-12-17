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
        crashEpisodeStories: [:]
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
