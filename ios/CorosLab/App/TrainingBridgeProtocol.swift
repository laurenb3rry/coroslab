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

/// Shared contract between AppStore (owned by Wave 2A) and Training feature views (owned by Wave 2B).
@MainActor
public protocol TrainingDataProviding: AnyObject {
    var workouts: [WorkoutSummaryRow] { get }
    var allNightRows: [DailyNightRow] { get }
    var portfolioSummary: PortfolioTrendsSummary? { get }
    var activeCyclingRecovery: CyclingRecoveryResult? { get }
    var trainingSubTab: TrainingSubTab { get set }
    var selectedWorkoutId: String? { get set }
    var initialTrainingFilter: String? { get }
    var isLoading: Bool { get }
    func loadWorkoutInspection(workoutId: String) async -> WorkoutInspectionRecord?
}
