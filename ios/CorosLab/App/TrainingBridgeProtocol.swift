import Foundation
import CorosLabCore

public enum CorosMainTab: String, CaseIterable, Sendable {
    case state
    case web
    case rhythm
    case training
}

public enum TrainingSubTab: String, CaseIterable, Sendable {
    case atlas
    case trends
}

/// Shared contract between AppStore and Training feature views (including Body Review & Experts).
@MainActor
public protocol TrainingDataProviding: AnyObject {
    var workouts: [WorkoutSummaryRow] { get }
    var allNightRows: [DailyNightRow] { get }
    var portfolioSummary: PortfolioTrendsSummary? { get }
    var activeCyclingRecovery: CyclingRecoveryResult? { get }
    var trainingSubTab: TrainingSubTab { get set }
    var selectedWorkoutId: String? { get set }
    var initialTrainingFilter: String? { get }
    var initialBodyPage: String? { get }
    var initialBodyPads: [String] { get }
    var isLoading: Bool { get }
    var reviewedWorkoutIds: Set<String> { get }
    var mostRecentRunWorkoutId: String? { get }
    func loadWorkoutInspection(workoutId: String) async -> WorkoutInspectionRecord?
    func isWorkoutEligibleForBodyReview(_ workout: WorkoutSummaryRow) -> Bool
    func loadBodyReview(workoutId: String) async -> BodyReviewRecord?
    func commitBodyReviewAndDiagnose(
        record: WorkoutInspectionRecord,
        frontRegions: [BodyRegionSelection],
        backRegions: [BodyRegionSelection],
        stopMicrostructure: RunningStopMicrostructureResult?
    ) async -> BodyReviewRecord
    func evaluateWorkoutCouncil(
        record: WorkoutInspectionRecord,
        bodyReview: BodyReviewRecord?,
        stopMicrostructure: RunningStopMicrostructureResult?
    ) async -> WorkoutExpertReport?
}
