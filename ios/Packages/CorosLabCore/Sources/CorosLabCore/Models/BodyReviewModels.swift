import Foundation

// MARK: - Body Review Canonical Enums

public enum BodySide: String, Codable, Sendable, CaseIterable {
    case front
    case back
}

public enum BodyLateralSide: String, Codable, Sendable, CaseIterable {
    case left
    case right
    case center

    public var shortPrefix: String {
        switch self {
        case .left: return "L"
        case .right: return "R"
        case .center: return ""
        }
    }

    public var adjective: String {
        switch self {
        case .left: return "Left"
        case .right: return "Right"
        case .center: return ""
        }
    }
}

public enum ClinicalRiskTier: String, Codable, Sendable, CaseIterable, Comparable {
    case green
    case amber
    case coral

    private var severityRank: Int {
        switch self {
        case .green: return 0
        case .amber: return 1
        case .coral: return 2
        }
    }

    public static func < (lhs: ClinicalRiskTier, rhs: ClinicalRiskTier) -> Bool {
        lhs.severityRank < rhs.severityRank
    }

    public var escalated: ClinicalRiskTier {
        switch self {
        case .green: return .amber
        case .amber: return .coral
        case .coral: return .coral
        }
    }

    public var accentTone: LensAccentTone {
        switch self {
        case .green: return .mint
        case .amber: return .amber
        case .coral: return .coral
        }
    }

    public var badgeLabel: String {
        switch self {
        case .green: return "CLEAR"
        case .amber: return "LOAD WATCH"
        case .coral: return "CLINICAL CAUTION"
        }
    }
}

// MARK: - Canonical 33-Pad Anatomical Region Metadata (17 Front + 16 Back)

public struct CanonicalBodyRegion: Codable, Sendable, Equatable, Identifiable {
    public var id: String { regionId }
    public let regionId: String
    public let baseGroup: String
    public let bodySide: BodySide
    public let side: BodyLateralSide
    public let displayName: String
    public let shortLabel: String
    public let primarySports: [String]

    enum CodingKeys: String, CodingKey {
        case regionId = "region_id"
        case baseGroup = "base_group"
        case bodySide = "body_side"
        case side
        case displayName = "display_name"
        case shortLabel = "short_label"
        case primarySports = "primary_sports"
    }

    public init(
        regionId: String,
        baseGroup: String,
        bodySide: BodySide,
        side: BodyLateralSide,
        displayName: String,
        shortLabel: String,
        primarySports: [String]
    ) {
        self.regionId = regionId
        self.baseGroup = baseGroup
        self.bodySide = bodySide
        self.side = side
        self.displayName = displayName
        self.shortLabel = shortLabel
        self.primarySports = primarySports
    }

    /// 17 Front anatomical pads (9 anatomical families) matching `v10_architecture_contract.md` Section 2.7 verbatim.
    public static let frontCatalog: [CanonicalBodyRegion] = [
        CanonicalBodyRegion(
            regionId: "front_shoulder_l", baseGroup: "front_shoulder", bodySide: .front, side: .left,
            displayName: "Left Front Shoulder", shortLabel: "L FRONT SHOULDER",
            primarySports: ["swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "front_shoulder_r", baseGroup: "front_shoulder", bodySide: .front, side: .right,
            displayName: "Right Front Shoulder", shortLabel: "R FRONT SHOULDER",
            primarySports: ["swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "front_chest_l", baseGroup: "chest", bodySide: .front, side: .left,
            displayName: "Left Chest", shortLabel: "L CHEST",
            primarySports: ["swimming"]
        ),
        CanonicalBodyRegion(
            regionId: "front_chest_r", baseGroup: "chest", bodySide: .front, side: .right,
            displayName: "Right Chest", shortLabel: "R CHEST",
            primarySports: ["swimming"]
        ),
        CanonicalBodyRegion(
            regionId: "front_arm_l", baseGroup: "front_arm", bodySide: .front, side: .left,
            displayName: "Left Bicep / Forearm", shortLabel: "L ARM",
            primarySports: ["swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "front_arm_r", baseGroup: "front_arm", bodySide: .front, side: .right,
            displayName: "Right Bicep / Forearm", shortLabel: "R ARM",
            primarySports: ["swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "front_core", baseGroup: "core", bodySide: .front, side: .center,
            displayName: "Core / Abs", shortLabel: "CORE",
            primarySports: ["running", "swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "front_hip_flexor_l", baseGroup: "hip_flexor", bodySide: .front, side: .left,
            displayName: "Left Hip Flexor / Groin", shortLabel: "L HIP FLEXOR",
            primarySports: ["running", "cycling", "swimming"]
        ),
        CanonicalBodyRegion(
            regionId: "front_hip_flexor_r", baseGroup: "hip_flexor", bodySide: .front, side: .right,
            displayName: "Right Hip Flexor / Groin", shortLabel: "R HIP FLEXOR",
            primarySports: ["running", "cycling", "swimming"]
        ),
        CanonicalBodyRegion(
            regionId: "front_quad_l", baseGroup: "quad", bodySide: .front, side: .left,
            displayName: "Left Quad", shortLabel: "L QUAD",
            primarySports: ["running", "cycling", "swimming"]
        ),
        CanonicalBodyRegion(
            regionId: "front_quad_r", baseGroup: "quad", bodySide: .front, side: .right,
            displayName: "Right Quad", shortLabel: "R QUAD",
            primarySports: ["running", "cycling", "swimming"]
        ),
        CanonicalBodyRegion(
            regionId: "front_knee_l", baseGroup: "knee", bodySide: .front, side: .left,
            displayName: "Left Knee", shortLabel: "L KNEE",
            primarySports: ["running", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "front_knee_r", baseGroup: "knee", bodySide: .front, side: .right,
            displayName: "Right Knee", shortLabel: "R KNEE",
            primarySports: ["running", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "front_shin_l", baseGroup: "shin", bodySide: .front, side: .left,
            displayName: "Left Shin", shortLabel: "L SHIN",
            primarySports: ["running"]
        ),
        CanonicalBodyRegion(
            regionId: "front_shin_r", baseGroup: "shin", bodySide: .front, side: .right,
            displayName: "Right Shin", shortLabel: "R SHIN",
            primarySports: ["running"]
        ),
        CanonicalBodyRegion(
            regionId: "front_ankle_foot_l", baseGroup: "ankle_foot", bodySide: .front, side: .left,
            displayName: "Left Ankle / Foot", shortLabel: "L ANKLE / FOOT",
            primarySports: ["running", "swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "front_ankle_foot_r", baseGroup: "ankle_foot", bodySide: .front, side: .right,
            displayName: "Right Ankle / Foot", shortLabel: "R ANKLE / FOOT",
            primarySports: ["running", "swimming", "cycling"]
        ),
    ]

    /// 16 Back anatomical pads (9 anatomical families) matching `v10_architecture_contract.md` Section 2.7 verbatim.
    public static let backCatalog: [CanonicalBodyRegion] = [
        CanonicalBodyRegion(
            regionId: "back_neck_traps", baseGroup: "neck_traps", bodySide: .back, side: .center,
            displayName: "Neck / Upper Traps", shortLabel: "NECK / TRAPS",
            primarySports: ["swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_shoulder_l", baseGroup: "rear_shoulder", bodySide: .back, side: .left,
            displayName: "Left Rear Shoulder / Scapula", shortLabel: "L REAR SHOULDER",
            primarySports: ["swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_shoulder_r", baseGroup: "rear_shoulder", bodySide: .back, side: .right,
            displayName: "Right Rear Shoulder / Scapula", shortLabel: "R REAR SHOULDER",
            primarySports: ["swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_lat_mid_l", baseGroup: "lat_mid_back", bodySide: .back, side: .left,
            displayName: "Left Lat / Mid-Back", shortLabel: "L LAT / BACK",
            primarySports: ["swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_lat_mid_r", baseGroup: "lat_mid_back", bodySide: .back, side: .right,
            displayName: "Right Lat / Mid-Back", shortLabel: "R LAT / BACK",
            primarySports: ["swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_arm_l", baseGroup: "back_arm", bodySide: .back, side: .left,
            displayName: "Left Tricep / Forearm", shortLabel: "L TRICEP",
            primarySports: ["swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_arm_r", baseGroup: "back_arm", bodySide: .back, side: .right,
            displayName: "Right Tricep / Forearm", shortLabel: "R TRICEP",
            primarySports: ["swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_lower_back", baseGroup: "lower_back", bodySide: .back, side: .center,
            displayName: "Lower Back", shortLabel: "LOWER BACK",
            primarySports: ["cycling", "running", "swimming"]
        ),
        CanonicalBodyRegion(
            regionId: "back_glute_l", baseGroup: "glute", bodySide: .back, side: .left,
            displayName: "Left Glute / Hip", shortLabel: "L GLUTE",
            primarySports: ["running", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_glute_r", baseGroup: "glute", bodySide: .back, side: .right,
            displayName: "Right Glute / Hip", shortLabel: "R GLUTE",
            primarySports: ["running", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_hamstring_l", baseGroup: "hamstring", bodySide: .back, side: .left,
            displayName: "Left Hamstring", shortLabel: "L HAMSTRING",
            primarySports: ["running", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_hamstring_r", baseGroup: "hamstring", bodySide: .back, side: .right,
            displayName: "Right Hamstring", shortLabel: "R HAMSTRING",
            primarySports: ["running", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_calf_l", baseGroup: "calf", bodySide: .back, side: .left,
            displayName: "Left Calf", shortLabel: "L CALF",
            primarySports: ["running", "swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_calf_r", baseGroup: "calf", bodySide: .back, side: .right,
            displayName: "Right Calf", shortLabel: "R CALF",
            primarySports: ["running", "swimming", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_achilles_heel_l", baseGroup: "achilles", bodySide: .back, side: .left,
            displayName: "Left Achilles / Heel", shortLabel: "L ACHILLES",
            primarySports: ["running", "cycling"]
        ),
        CanonicalBodyRegion(
            regionId: "back_achilles_heel_r", baseGroup: "achilles", bodySide: .back, side: .right,
            displayName: "Right Achilles / Heel", shortLabel: "R ACHILLES",
            primarySports: ["running", "cycling"]
        ),
    ]

    public static let allCatalog: [CanonicalBodyRegion] = frontCatalog + backCatalog

    public static let byId: [String: CanonicalBodyRegion] = Dictionary(
        uniqueKeysWithValues: allCatalog.map { ($0.regionId, $0) }
    )

    public static func region(for regionId: String) -> CanonicalBodyRegion? {
        byId[regionId]
    }

    public static func catalog(for side: BodySide) -> [CanonicalBodyRegion] {
        side == .front ? frontCatalog : backCatalog
    }

    public static func sportRelevantBaseGroups(for sportGroup: String) -> [String] {
        let normalized = sportGroup.lowercased()
        var seen = Set<String>()
        var result: [String] = []
        for region in allCatalog where region.primarySports.contains(normalized) {
            if seen.insert(region.baseGroup).inserted {
                result.append(region.baseGroup)
            }
        }
        return result
    }

    public static func baseGroupDisplayName(_ baseGroup: String) -> String {
        switch baseGroup {
        case "front_shoulder": return "Front Shoulder"
        case "chest": return "Chest"
        case "front_arm": return "Bicep / Forearm"
        case "core": return "Core / Abs"
        case "hip_flexor": return "Hip Flexor / Groin"
        case "quad": return "Quad"
        case "knee": return "Knee"
        case "shin": return "Shin"
        case "ankle_foot": return "Ankle / Foot"
        case "neck_traps": return "Neck / Upper Traps"
        case "rear_shoulder": return "Rear Shoulder / Scapula"
        case "lat_mid_back": return "Lats / Mid-Back"
        case "back_arm": return "Tricep / Forearm"
        case "lower_back": return "Lower Back"
        case "glute": return "Glute / Hip"
        case "hamstring": return "Hamstring"
        case "calf": return "Calf"
        case "achilles": return "Achilles / Heel"
        default:
            return baseGroup
                .replacingOccurrences(of: "_", with: " ")
                .capitalized
        }
    }
}

// MARK: - Body Review Selection, Clinical Diagnosis & Persistence Models

public struct BodyRegionSelection: Codable, Sendable, Equatable, Identifiable {
    public var id: String { regionId }
    public let regionId: String          // e.g. "back_calf_l"
    public let baseGroup: String         // e.g. "calf"
    public let side: BodyLateralSide     // .left | .right | .center
    public let severity: Int             // 1 = tight/sore, 2 = sharp/pain

    public init(
        regionId: String,
        baseGroup: String,
        side: BodyLateralSide,
        severity: Int = 1
    ) {
        self.regionId = regionId
        self.baseGroup = baseGroup
        self.side = side
        self.severity = max(1, min(2, severity))
    }

    public init?(regionId: String, severity: Int = 1) {
        guard let meta = CanonicalBodyRegion.region(for: regionId) else { return nil }
        self.init(regionId: meta.regionId, baseGroup: meta.baseGroup, side: meta.side, severity: severity)
    }

    public var isSharp: Bool { severity >= 2 }

    public var displayName: String {
        if let meta = CanonicalBodyRegion.region(for: regionId) {
            return meta.displayName
        }
        let base = CanonicalBodyRegion.baseGroupDisplayName(baseGroup)
        return side == .center ? base : "\(side.adjective) \(base)"
    }

    public var shortLabel: String {
        if let meta = CanonicalBodyRegion.region(for: regionId) {
            return meta.shortLabel
        }
        let base = CanonicalBodyRegion.baseGroupDisplayName(baseGroup).uppercased()
        return side == .center ? base : "\(side.shortPrefix) \(base)"
    }
}

public struct ClinicalFinding: Codable, Sendable, Equatable, Identifiable {
    public var id: String { ruleId }
    public let ruleId: String
    public let regionLabels: [String]
    public let riskTier: ClinicalRiskTier
    public let isUnilateral: Bool
    public let isRecurring: Bool
    public let headline: String
    public let mechanism: String
    public let differentialCheck: String
    public let recoveryProtocol: [String]
    public let nextSessionAdjustment: String
    public let redFlagWatch: String?

    public init(
        ruleId: String,
        regionLabels: [String],
        riskTier: ClinicalRiskTier,
        isUnilateral: Bool,
        isRecurring: Bool,
        headline: String,
        mechanism: String,
        differentialCheck: String,
        recoveryProtocol: [String],
        nextSessionAdjustment: String,
        redFlagWatch: String?
    ) {
        self.ruleId = ruleId
        self.regionLabels = regionLabels
        self.riskTier = riskTier
        self.isUnilateral = isUnilateral
        self.isRecurring = isRecurring
        self.headline = headline
        self.mechanism = mechanism
        self.differentialCheck = differentialCheck
        self.recoveryProtocol = recoveryProtocol
        self.nextSessionAdjustment = nextSessionAdjustment
        self.redFlagWatch = redFlagWatch
    }
}

public struct SportsDoctorDiagnosis: Codable, Sendable, Equatable {
    public let generatedAtEpoch: Int64
    public let overallRiskTier: ClinicalRiskTier
    public let headline: String
    public let clinicalSummary: String
    public let expertIntegrationSentence: String // Injected into Page 0 WorkoutDetailView!
    public let primaryFinding: ClinicalFinding
    public let secondaryFindings: [ClinicalFinding]
    public let telemetryEvidenceTags: [String]
    public let recoveryProtocol: [String]
    public let nextSessionAdjustment: String
    public let redFlagWatch: String?

    public init(
        generatedAtEpoch: Int64,
        overallRiskTier: ClinicalRiskTier,
        headline: String,
        clinicalSummary: String,
        expertIntegrationSentence: String,
        primaryFinding: ClinicalFinding,
        secondaryFindings: [ClinicalFinding],
        telemetryEvidenceTags: [String],
        recoveryProtocol: [String],
        nextSessionAdjustment: String,
        redFlagWatch: String?
    ) {
        self.generatedAtEpoch = generatedAtEpoch
        self.overallRiskTier = overallRiskTier
        self.headline = headline
        self.clinicalSummary = clinicalSummary
        self.expertIntegrationSentence = expertIntegrationSentence
        self.primaryFinding = primaryFinding
        self.secondaryFindings = secondaryFindings
        self.telemetryEvidenceTags = telemetryEvidenceTags
        self.recoveryProtocol = recoveryProtocol
        self.nextSessionAdjustment = nextSessionAdjustment
        self.redFlagWatch = redFlagWatch
    }
}

public struct BodyReviewRecord: Codable, Sendable, Equatable, Identifiable {
    public var id: String { workoutId }
    public let workoutId: String
    public let sportType: String
    public let completedAtEpoch: Int64
    public let frontRegions: [BodyRegionSelection]
    public let backRegions: [BodyRegionSelection]
    public let doctorDiagnosis: SportsDoctorDiagnosis?
    public let reviewVersion: Int
    public let updatedAtEpoch: Int64

    public init(
        workoutId: String,
        sportType: String,
        completedAtEpoch: Int64,
        frontRegions: [BodyRegionSelection],
        backRegions: [BodyRegionSelection],
        doctorDiagnosis: SportsDoctorDiagnosis?,
        reviewVersion: Int = 1,
        updatedAtEpoch: Int64
    ) {
        self.workoutId = workoutId
        self.sportType = sportType
        self.completedAtEpoch = completedAtEpoch
        self.frontRegions = frontRegions
        self.backRegions = backRegions
        self.doctorDiagnosis = doctorDiagnosis
        self.reviewVersion = reviewVersion
        self.updatedAtEpoch = updatedAtEpoch
    }

    public var allRegions: [BodyRegionSelection] { frontRegions + backRegions }
    public var hasSoreness: Bool { !frontRegions.isEmpty || !backRegions.isEmpty }
    public var hasSharpPain: Bool { allRegions.contains { $0.isSharp } }
}

// MARK: - Body Review Eligibility Gate

public enum BodyReviewEligibility: Sendable {
    public static func isEligibleSport(sport: String, subSport: String) -> Bool {
        let s = sport.lowercased()
        let ss = subSport.lowercased()
        if s == "running" || s == "swimming" || s == "cycling" { return true }
        return [
            "road_run", "trail_run", "track_run",
            "open_water_swim", "pool_swim", "lap_swimming",
            "road_cycling", "gravel_cycling", "indoor_cycling", "mountain_biking",
        ].contains(ss)
    }

    public static func isRunningWorkout(sport: String, subSport: String) -> Bool {
        sport.lowercased() == "running"
            || ["road_run", "trail_run", "track_run"].contains(subSport.lowercased())
    }

    public static func isSwimmingWorkout(sport: String, subSport: String) -> Bool {
        sport.lowercased() == "swimming"
            || ["open_water_swim", "pool_swim", "lap_swimming"].contains(subSport.lowercased())
    }

    public static func isCyclingWorkout(sport: String, subSport: String) -> Bool {
        sport.lowercased() == "cycling"
            || ["road_cycling", "gravel_cycling", "indoor_cycling", "mountain_biking"].contains(subSport.lowercased())
    }

    public static func canonicalSportGroup(sport: String, subSport: String) -> String {
        if isRunningWorkout(sport: sport, subSport: subSport) { return "running" }
        if isSwimmingWorkout(sport: sport, subSport: subSport) { return "swimming" }
        if isCyclingWorkout(sport: sport, subSport: subSport) { return "cycling" }
        return sport.lowercased()
    }

    public static func isEligible(
        workout: WorkoutSummaryRow,
        mostRecentRunWorkoutId: String?,
        hasExistingReview: Bool,
        profile: PersonalProfileConfig = PersonalProfileStore.current
    ) -> Bool {
        if hasExistingReview { return true }
        guard isEligibleSport(sport: workout.sport, subSport: workout.subSport) else { return false }
        if workout.localDate >= profile.bodyReviewCutoffDate { return true }
        if profile.bodyReviewEnableMostRecentRun,
           let latestId = mostRecentRunWorkoutId,
           workout.workoutId == latestId {
            return true
        }
        if profile.bodyReviewExtraWorkoutIds.contains(workout.workoutId) { return true }
        return false
    }
}
