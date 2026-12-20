import AuthenticationServices
import CorosLabCore
import Foundation
import Observation
#if canImport(UIKit)
import UIKit
#endif

public enum StateSubTab: String, CaseIterable, Sendable {
    case today
    case trends
}

public enum WebSubTab: String, CaseIterable, Sendable {
    case live
    case simulate
}

public enum OAuthRedirectPreference: String, CaseIterable, Sendable {
    case cloudflareShim
    case universalLink
}

public struct LaunchArgumentsConfig: Sendable, Equatable {
    public var initialTab: CorosMainTab?
    public var initialStateSubTab: StateSubTab?
    public var initialWebSubTab: WebSubTab?
    public var initialTrainingSubTab: TrainingSubTab?
    public var initialBioDate: String?
    public var scrollToBreakdown: Bool
    public var initialWorkoutId: String?
    public var initialExpandLens: String?
    public var initialExpandNode: String?
    public var initialTrainingFilter: String?
    public var initialSimStress: Double?
    public var initialBodyPage: String?
    public var initialBodyPads: [String]

    public static func parse(from arguments: [String] = ProcessInfo.processInfo.arguments) -> LaunchArgumentsConfig {
        var cfg = LaunchArgumentsConfig(
            initialTab: nil,
            initialStateSubTab: nil,
            initialWebSubTab: nil,
            initialTrainingSubTab: nil,
            initialBioDate: nil,
            scrollToBreakdown: false,
            initialWorkoutId: nil,
            initialExpandLens: nil,
            initialExpandNode: nil,
            initialTrainingFilter: nil,
            initialSimStress: nil,
            initialBodyPage: nil,
            initialBodyPads: []
        )

        var idx = 0
        while idx < arguments.count {
            let arg = arguments[idx]
            let nextVal: String? = (idx + 1 < arguments.count) ? arguments[idx + 1] : nil

            switch arg {
            case "--coros-tab":
                if let val = nextVal?.lowercased(), let tab = CorosMainTab(rawValue: val) {
                    cfg.initialTab = tab
                    idx += 1
                }
            case "--coros-subtab":
                if let val = nextVal?.lowercased() {
                    if let s = StateSubTab(rawValue: val) { cfg.initialStateSubTab = s }
                    if let w = WebSubTab(rawValue: val) { cfg.initialWebSubTab = w }
                    if let t = TrainingSubTab(rawValue: val) { cfg.initialTrainingSubTab = t }
                    idx += 1
                }
            case "--coros-date":
                if let val = nextVal, val.count == 10 {
                    cfg.initialBioDate = val
                    idx += 1
                }
            case "--coros-scroll-breakdown":
                cfg.scrollToBreakdown = true
            case "--coros-workout-id":
                if let val = nextVal, !val.isEmpty {
                    cfg.initialWorkoutId = val
                    idx += 1
                }
            case "--coros-expand-lens":
                if let val = nextVal, !val.isEmpty {
                    cfg.initialExpandLens = val.lowercased()
                    idx += 1
                }
            case "--coros-expand-node":
                if let val = nextVal, !val.isEmpty {
                    cfg.initialExpandNode = val
                    idx += 1
                }
            case "--coros-training-filter":
                if let val = nextVal, !val.isEmpty {
                    cfg.initialTrainingFilter = val.lowercased()
                    idx += 1
                }
            case "--coros-sim-stress":
                if let val = nextVal, let num = Double(val), num.isFinite {
                    cfg.initialSimStress = num
                    idx += 1
                }
            case "--coros-body-page":
                if let val = nextVal, !val.isEmpty {
                    cfg.initialBodyPage = val.lowercased()
                    idx += 1
                }
            case "--coros-body-pads":
                if let val = nextVal, !val.isEmpty {
                    cfg.initialBodyPads = val.split(separator: ",").map(String.init)
                    idx += 1
                }
            default:
                break
            }
            idx += 1
        }
        return cfg
    }
}

private struct BootPayload: Sendable {
    let dbManager: DatabaseManager
    let repository: CorosRepository
    let registry: LockedModelRegistry
    let allNights: [DailyNightRow]
    let workouts: [WorkoutSummaryRow]
    let mostRecentRunWorkoutId: String?
    let reviewedWorkoutIds: Set<String>
    let portfolioSummary: PortfolioTrendsSummary
    let activeCyclingRecovery: CyclingRecoveryResult?
    let selectedBioDate: String
    let snapshot: DailyStateSnapshot?
    let trail7Days: [EquilibriumVector]
    let intraday: NightIntradayBundle?
    let actogramDays: [ActogramDayRow]
    let causalLive: CausalGraphEvaluation?
    let defaultCounterfactual: CounterfactualRequest
    let counterfactualResponse: CounterfactualResponse?
    let causalSimulated: CausalGraphEvaluation?
    let sleepExpertReport: SleepExpertReport?
    let remainingFitQuota: Int
    let lastSyncEpoch: Int64?
}

private struct DateSelectionPayload: Sendable {
    let selectedBioDate: String
    let snapshot: DailyStateSnapshot?
    let trail7Days: [EquilibriumVector]
    let intraday: NightIntradayBundle?
    let actogramDays: [ActogramDayRow]
    let causalLive: CausalGraphEvaluation?
    let defaultCounterfactual: CounterfactualRequest
    let counterfactualResponse: CounterfactualResponse?
    let causalSimulated: CausalGraphEvaluation?
    let sleepExpertReport: SleepExpertReport?
}

@MainActor
@Observable
public final class AppStore: TrainingDataProviding {
    public static let shared = AppStore()

    // MARK: - Navigation & UI State

    public var selectedTab: CorosMainTab = .state
    public var stateSubTab: StateSubTab = .today
    public var webSubTab: WebSubTab = .live
    public var trainingSubTab: TrainingSubTab = .atlas
    public var selectedWorkoutId: String?
    public var shouldScrollToBreakdown: Bool = false
    public var isSyncSettingsPresented: Bool = false
    public var initialExpandLens: String?
    public var initialExpandNode: String?
    public var initialTrainingFilter: String?
    public var initialBodyPage: String?
    public var initialBodyPads: [String] = []

    // MARK: - Data State (Immutable Sendable Snapshots Published on MainActor)

    public var isLoading: Bool = true
    public var bootError: String?
    public var allNightRows: [DailyNightRow] = []
    public var selectedBioDate: String = ""
    public var latestWornBioDate: String = ""
    public var currentSnapshot: DailyStateSnapshot?
    public var trail7Days: [EquilibriumVector] = []
    public var selectedIntraday: NightIntradayBundle?
    public var actogramDays: [ActogramDayRow] = []
    public var pdlmoHistory: [(bioDate: String, pdlmoHr: Double?)] = []

    public var workouts: [WorkoutSummaryRow] = []
    public var mostRecentRunWorkoutId: String? = nil
    public var reviewedWorkoutIds: Set<String> = []
    public var portfolioSummary: PortfolioTrendsSummary?
    public var activeCyclingRecovery: CyclingRecoveryResult?
    public var currentSleepExpertReport: SleepExpertReport? = nil

    public var causalGraphLive: CausalGraphEvaluation?
    public var causalGraphSimulated: CausalGraphEvaluation?
    public var counterfactualRequest: CounterfactualRequest = CounterfactualRequest(
        onsetStress: 30.0,
        cyclingTrimp: 0.0,
        sleepDurationHr: 7.0,
        morningBaySwim: false,
        dimLights10PM: false
    )
    public var counterfactualResponse: CounterfactualResponse?

    // MARK: - Sync & Auth State

    public var oauthAuthState: OAuthAuthState = .signedOut
    public var isSyncing: Bool = false
    public var lastSyncDateText: String = "SEED ARCHIVE"
    public var remainingFitQuota: Int = CorosRepository.fitQuotaDailyLimit
    public var healthKitAuthorized: Bool = false
    public var syncStatusSummary: String?
    public var syncBannerError: String?

    public var redirectPreference: OAuthRedirectPreference {
        didSet {
            UserDefaults.standard.set(redirectPreference.rawValue, forKey: Self.redirectPrefKey)
            rebuildOAuthServices()
        }
    }

    public var cloudflareShimURLString: String {
        didSet {
            UserDefaults.standard.set(cloudflareShimURLString, forKey: Self.shimURLKey)
            rebuildOAuthServices()
        }
    }

    public var universalLinkHost: String {
        didSet {
            UserDefaults.standard.set(universalLinkHost, forKey: Self.ulHostKey)
            rebuildOAuthServices()
        }
    }

    // MARK: - Private Services & Cache

    private static let redirectPrefKey = "coroslab.oauth.redirectPreference"
    private static let shimURLKey = "coroslab.oauth.cloudflareShimURL"
    private static let ulHostKey = "coroslab.oauth.universalLinkHost"
    private static let healthKitAuthorizedKey = "coroslab.healthkit.authorized"
    private static let defaultShimURL = "https://YOUR_GITHUB_USERNAME.github.io/coroslab-oauth/callback.html"
    private static let defaultULHost = "coroslab.app"

    private let launchConfig: LaunchArgumentsConfig
    private var dbManager: DatabaseManager?
    private var repository: CorosRepository?
    private var registry: LockedModelRegistry = .defaultLocked
    private var tokenManager: OAuthTokenManager?
    private var mcpClient: CorosMCPClient?
    private var syncCoordinator: SyncCoordinator?
    #if canImport(HealthKit)
    private var healthKitManager: HealthKitManager?
    #endif
    private var pendingOAuthRequest: OAuthAuthorizationRequest?
    private var activeAuthSession: ASWebAuthenticationSession?
    private var authPresentationAnchor: OAuthPresentationAnchorProvider?
    private var dateSelectTask: Task<Void, Never>?
    private var bootTask: Task<Void, Never>?
    private var lastSyncEpoch: Int64?
    private var hasBooted = false

    private var isAutomatedTestRun: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || launchConfig.initialBioDate != nil
    }

    public init(launchConfig: LaunchArgumentsConfig = LaunchArgumentsConfig.parse()) {
        self.launchConfig = launchConfig
        let savedPref = UserDefaults.standard.string(forKey: Self.redirectPrefKey)
            .flatMap(OAuthRedirectPreference.init(rawValue:)) ?? .cloudflareShim
        self.redirectPreference = savedPref
        self.cloudflareShimURLString = UserDefaults.standard.string(forKey: Self.shimURLKey) ?? Self.defaultShimURL
        self.universalLinkHost = UserDefaults.standard.string(forKey: Self.ulHostKey) ?? Self.defaultULHost
        self.healthKitAuthorized = UserDefaults.standard.bool(forKey: Self.healthKitAuthorizedKey)

        // Apply deterministic launch arguments immediately
        if let tab = launchConfig.initialTab {
            self.selectedTab = tab
        }
        if let s = launchConfig.initialStateSubTab {
            self.stateSubTab = s
        }
        if let w = launchConfig.initialWebSubTab {
            self.webSubTab = w
        }
        if let t = launchConfig.initialTrainingSubTab {
            self.trainingSubTab = t
        }
        if launchConfig.scrollToBreakdown {
            self.shouldScrollToBreakdown = true
        }
        if let wid = launchConfig.initialWorkoutId {
            self.selectedWorkoutId = wid
        }
        self.initialExpandLens = launchConfig.initialExpandLens
        self.initialExpandNode = launchConfig.initialExpandNode
        self.initialTrainingFilter = launchConfig.initialTrainingFilter
        self.initialBodyPage = launchConfig.initialBodyPage
        self.initialBodyPads = launchConfig.initialBodyPads
    }

    // MARK: - Boot & Database Unpack (Strictly Off MainActor)

    public func bootIfNeeded() async {
        if let existing = bootTask {
            await existing.value
            return
        }
        guard !hasBooted else { return }

        let task = Task { @MainActor in
            await self.performBoot()
        }
        bootTask = task
        await task.value
        bootTask = nil
    }

    private func performBoot() async {
        guard !hasBooted else { return }
        hasBooted = true
        isLoading = true
        bootError = nil

        let requestedDate = launchConfig.initialBioDate

        do {
            let payload = try await Task.detached(priority: .userInitiated) {
                try await Self.performOffMainBoot(requestedBioDate: requestedDate)
            }.value

            self.dbManager = payload.dbManager
            self.repository = payload.repository
            self.registry = payload.registry
            self.allNightRows = payload.allNights
            self.workouts = payload.workouts
            self.mostRecentRunWorkoutId = payload.mostRecentRunWorkoutId
            self.reviewedWorkoutIds = payload.reviewedWorkoutIds
            self.portfolioSummary = payload.portfolioSummary
            self.activeCyclingRecovery = payload.activeCyclingRecovery
            self.latestWornBioDate = payload.allNights.last(where: { $0.hasMainSleep })?.bioDate
                ?? payload.allNights.last?.bioDate
                ?? payload.selectedBioDate
            self.selectedBioDate = payload.selectedBioDate
            self.currentSnapshot = payload.snapshot
            self.trail7Days = payload.trail7Days
            self.selectedIntraday = payload.intraday
            self.actogramDays = payload.actogramDays
            self.pdlmoHistory = payload.allNights.suffix(90).map { ($0.bioDate, $0.pdlmoHr) }
            self.causalGraphLive = payload.causalLive
            self.counterfactualRequest = payload.defaultCounterfactual
            self.counterfactualResponse = payload.counterfactualResponse
            self.causalGraphSimulated = payload.causalSimulated
            self.currentSleepExpertReport = payload.sleepExpertReport
            self.remainingFitQuota = payload.remainingFitQuota
            self.lastSyncEpoch = payload.lastSyncEpoch
            self.lastSyncDateText = Self.formatLastSyncEpoch(payload.lastSyncEpoch)
            self.isLoading = false

            if let simStress = launchConfig.initialSimStress {
                var req = payload.defaultCounterfactual
                req.onsetStress = min(60.0, max(15.0, simStress))
                updateCounterfactual(req)
            }

            rebuildOAuthServices()
            if let tm = tokenManager {
                self.oauthAuthState = await tm.authState
            }

            // Reconcile permanent iOS HealthKit authorization and automatically re-register
            // HKObserverQuery listeners on every cold launch (including background wakes).
            await refreshHealthKitStatusAndRegisterObservers()

            // Drain any HealthKit wakes that arrived while the device was locked.
            if !isAutomatedTestRun,
               let coord = syncCoordinator,
               let deferredOutcome = try? await coord.handleProtectedDataDidBecomeAvailable() {
                await applySyncOutcome(deferredOutcome, showWarnings: false)
            }
        } catch {
            self.bootError = error.localizedDescription
            self.isLoading = false
        }
    }

    nonisolated private static func performOffMainBoot(requestedBioDate: String?) async throws -> BootPayload {
        PersonalProfileStore.loadFromBundle(.main)
        ExpertWeightsStore.loadAtLaunch()
        let profile = PersonalProfileStore.current

        guard let seedURL = Bundle.main.url(forResource: "coros_seed", withExtension: "sqlite.gz") else {
            throw NSError(
                domain: "CorosLab.Boot",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Missing local coros_seed.sqlite.gz resource. Place your seed database in ios/CorosLab/Resources/coros_seed.sqlite.gz or connect HealthKit/COROS."]
            )
        }

        let appSupport = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let dbURL = appSupport
            .appendingPathComponent("CorosLab", isDirectory: true)
            .appendingPathComponent("coroslab.sqlite")

        let dbManager = try DatabaseManager.openOrUnpackSeed(
            seedGzipURL: seedURL,
            destinationURL: dbURL,
            minimumWorkouts: profile.minimumSeedWorkouts,
            minimumNightFeatures: profile.minimumSeedGoldNights
        )
        let repo = CorosRepository(databaseManager: dbManager)

        // Self-heal any post-seed live nights that have raw intraday HR samples but NULL Gold HR/Seesaw columns
        if let healDates = try? await repo.fetchPostSeedNightsNeedingHrSelfHeal(), !healDates.isEmpty {
            try? await repo.recomputeGoldNights(bioDates: healDates)
        }

        async let registryTask = repo.fetchModelRegistry()
        async let nightsTask = repo.fetchAllDailyNights()
        async let workoutsTask = repo.fetchWorkouts()
        async let latestRunTask = repo.mostRecentRunWorkoutId()
        async let reviewedIdsTask = repo.fetchReviewedWorkoutIds()
        async let quotaTask = repo.remainingFitQuota(todayISO: CorosMCPClient.utcTodayISO())
        async let lastSyncTask = repo.getSyncStateText(key: SyncCoordinator.lastMcpSyncKey)

        let registry = try await registryTask
        let allNights = try await nightsTask
        let workouts = try await workoutsTask
        let latestRunId = try? await latestRunTask
        let reviewedIds = (try? await reviewedIdsTask) ?? []
        let remainingQuota = try await quotaTask
        let lastSyncEpoch = (try await lastSyncTask).flatMap(Int64.init)

        let portfolioInputs = workouts.map(Self.mapToPortfolioInput)
        let portfolio = ActivityAnalyticsEngine.computePortfolioAndTrends(
            workouts: portfolioInputs,
            granularity: .quarter
        )

        // Resolve target bio_date
        let targetDate: String
        if let req = requestedBioDate, allNights.contains(where: { $0.bioDate == req }) {
            targetDate = req
        } else {
            targetDate = allNights.last(where: { $0.hasMainSleep })?.bioDate
                ?? allNights.last?.bioDate
                ?? registry.seedCutoffBioDate
        }

        // Compute cycling recovery banner relative to latest activity date or now
        let referenceEpoch = Self.computeReferenceEpoch(for: targetDate, allNights: allNights, workouts: workouts)
        let cyclingRecovery = Self.computeActiveCyclingRecovery(workouts: workouts, referenceEpoch: referenceEpoch)

        let selection = try await Self.buildDateSelection(
            bioDate: targetDate,
            allNights: allNights,
            workouts: workouts,
            registry: registry,
            repository: repo
        )

        return BootPayload(
            dbManager: dbManager,
            repository: repo,
            registry: registry,
            allNights: allNights,
            workouts: workouts,
            mostRecentRunWorkoutId: latestRunId,
            reviewedWorkoutIds: reviewedIds,
            portfolioSummary: portfolio,
            activeCyclingRecovery: cyclingRecovery,
            selectedBioDate: selection.selectedBioDate,
            snapshot: selection.snapshot,
            trail7Days: selection.trail7Days,
            intraday: selection.intraday,
            actogramDays: selection.actogramDays,
            causalLive: selection.causalLive,
            defaultCounterfactual: selection.defaultCounterfactual,
            counterfactualResponse: selection.counterfactualResponse,
            causalSimulated: selection.causalSimulated,
            sleepExpertReport: selection.sleepExpertReport,
            remainingFitQuota: remainingQuota,
            lastSyncEpoch: lastSyncEpoch
        )
    }

    // MARK: - Date Scrubbing & Selection (Off MainActor)

    public func selectBioDate(_ bioDate: String) {
        guard bioDate != selectedBioDate, let repo = repository else { return }
        selectedBioDate = bioDate
        dateSelectTask?.cancel()

        let nightsCopy = allNightRows
        let workoutsCopy = workouts
        let regCopy = registry

        dateSelectTask = Task {
            let result = await Task.detached(priority: .userInitiated) { () -> DateSelectionPayload? in
                try? await Self.buildDateSelection(
                    bioDate: bioDate,
                    allNights: nightsCopy,
                    workouts: workoutsCopy,
                    registry: regCopy,
                    repository: repo
                )
            }.value

            guard !Task.isCancelled, let payload = result, payload.selectedBioDate == self.selectedBioDate else {
                return
            }

            self.currentSnapshot = payload.snapshot
            self.trail7Days = payload.trail7Days
            self.selectedIntraday = payload.intraday
            self.actogramDays = payload.actogramDays
            self.causalGraphLive = payload.causalLive
            self.counterfactualRequest = payload.defaultCounterfactual
            self.counterfactualResponse = payload.counterfactualResponse
            self.causalGraphSimulated = payload.causalSimulated
            self.currentSleepExpertReport = payload.sleepExpertReport
        }
    }

    // MARK: - Synchronous <1ms Counterfactual Simulation

    public func updateCounterfactual(_ req: CounterfactualRequest) {
        counterfactualRequest = req
        guard let snap = currentSnapshot else { return }
        let eval = CausalGraphEngine.evaluate(
            snapshot: snap,
            hasMorningBaySwim: req.morningBaySwim,
            recentNights: allNightRows,
            recentWorkouts: workouts,
            counterfactual: req,
            registry: registry
        )
        causalGraphSimulated = eval
        counterfactualResponse = eval.counterfactualResult
    }

    public func resetCounterfactualToLive() {
        guard let snap = currentSnapshot,
              let row = allNightRows.first(where: { $0.bioDate == snap.bioDate }) else { return }
        let req = Self.makeDefaultCounterfactual(row: row, snapshot: snap, allNights: allNightRows)
        updateCounterfactual(req)
    }

    // MARK: - TrainingDataProviding Conformance (Including v10 Body Review & Experts)

    public func loadWorkoutInspection(workoutId: String) async -> WorkoutInspectionRecord? {
        guard let repo = repository else { return nil }
        return await Task.detached(priority: .userInitiated) {
            try? await repo.fetchWorkoutInspection(workoutId: workoutId)
        }.value
    }

    public func isWorkoutEligibleForBodyReview(_ workout: WorkoutSummaryRow) -> Bool {
        BodyReviewEligibility.isEligible(
            workout: workout,
            mostRecentRunWorkoutId: mostRecentRunWorkoutId,
            hasExistingReview: reviewedWorkoutIds.contains(workout.workoutId)
        )
    }

    public func loadBodyReview(workoutId: String) async -> BodyReviewRecord? {
        guard let repo = repository else { return nil }
        return await Task.detached(priority: .userInitiated) {
            try? await repo.fetchBodyReview(workoutId: workoutId)
        }.value
    }

    public func commitBodyReviewAndDiagnose(
        record: WorkoutInspectionRecord,
        frontRegions: [BodyRegionSelection],
        backRegions: [BodyRegionSelection],
        stopMicrostructure: RunningStopMicrostructureResult?
    ) async -> BodyReviewRecord {
        let nowEpoch = Int64(Date().timeIntervalSince1970)
        let workout = record.summary
        let sportGroup = BodyReviewEligibility.canonicalSportGroup(sport: workout.sport, subSport: workout.subSport)
        let repo = repository
        let nightsSnapshot = allNightRows
        let workoutsSnapshot = workouts
        let profileSnapshot = PersonalProfileStore.current
        let bundleSnapshot = ExpertWeightsStore.current

        let committed: BodyReviewRecord = await Task.detached(priority: .userInitiated) {
            // 1. Immediately persist raw regions so selections are never lost mid-spinner
            let initialRecord = BodyReviewRecord(
                workoutId: workout.workoutId,
                sportType: sportGroup,
                completedAtEpoch: nowEpoch,
                frontRegions: frontRegions,
                backRegions: backRegions,
                doctorDiagnosis: nil,
                reviewVersion: 1,
                updatedAtEpoch: nowEpoch
            )
            if let repo {
                try? await repo.upsertBodyReview(initialRecord)
            }

            let recentReviews = (try? await repo?.fetchRecentBodyReviews(limit: 20)) ?? []
            let onlinePayloads = (try? await repo?.fetchAllExpertOnlinePayloads()) ?? [:]
            let priors = onlinePayloads["sports_doctor_priors"]?.sorenessPriors ?? [:]

            // Resolve stop microstructure for runs if not passed in
            let resolvedStops: RunningStopMicrostructureResult?
            if let stopMicrostructure {
                resolvedStops = stopMicrostructure
            } else if BodyReviewEligibility.isRunningWorkout(sport: workout.sport, subSport: workout.subSport),
                      let tel = record.telemetry1Hz, tel.count > 0 {
                let sub = SportSubType(rawValue: workout.subSport) ?? .roadRun
                resolvedStops = RunningStopMicrostructureEngine.analyze(
                    telemetry: tel,
                    subSport: sub,
                    elapsedSec: workout.elapsedSec
                )
            } else {
                resolvedStops = nil
            }

            // Compute sport telemetry features for clinical rule correlation
            let councilDraft = ExpertsOrchestrator.evaluateWorkoutCouncil(
                record: record,
                allNights: nightsSnapshot,
                allWorkouts: workoutsSnapshot,
                bodyReview: nil,
                recentReviews: recentReviews,
                onlineStates: onlinePayloads,
                bundle: bundleSnapshot,
                profile: profileSnapshot
            )

            let diagnosis = SportsDoctorEngine.diagnose(
                workout: workout,
                frontRegions: frontRegions,
                backRegions: backRegions,
                priorNight: record.priorNight,
                stopMicrostructure: resolvedStops,
                extractedFeatures: councilDraft.extractedFeatures,
                recentReviews: recentReviews,
                sorenessPriors: priors,
                graph: bundleSnapshot.sportsDoctorGraph,
                nowEpoch: nowEpoch
            )

            let finalRecord = BodyReviewRecord(
                workoutId: workout.workoutId,
                sportType: sportGroup,
                completedAtEpoch: nowEpoch,
                frontRegions: frontRegions,
                backRegions: backRegions,
                doctorDiagnosis: diagnosis,
                reviewVersion: 1,
                updatedAtEpoch: Int64(Date().timeIntervalSince1970)
            )
            if let repo {
                try? await repo.upsertBodyReview(finalRecord)
                _ = try? await ExpertsOrchestrator.recordBodyReviewAndUpdatePriors(
                    repository: repo,
                    review: finalRecord,
                    nowEpoch: finalRecord.updatedAtEpoch
                )
            }
            return finalRecord
        }.value

        reviewedWorkoutIds.insert(committed.workoutId)
        await refreshSleepExpertReport()
        return committed
    }

    public func evaluateWorkoutCouncil(
        record: WorkoutInspectionRecord,
        bodyReview: BodyReviewRecord?,
        stopMicrostructure: RunningStopMicrostructureResult?
    ) async -> WorkoutExpertReport? {
        let repo = repository
        let nightsCopy = allNightRows
        let workoutsCopy = workouts
        let profileCopy = PersonalProfileStore.current
        let bundleCopy = ExpertWeightsStore.current

        return await Task.detached(priority: .userInitiated) {
            let recentReviews = (try? await repo?.fetchRecentBodyReviews(limit: 20)) ?? []
            let onlinePayloads = (try? await repo?.fetchAllExpertOnlinePayloads()) ?? [:]
            return ExpertsOrchestrator.evaluateWorkoutCouncil(
                record: record,
                allNights: nightsCopy,
                allWorkouts: workoutsCopy,
                bodyReview: bodyReview,
                recentReviews: recentReviews,
                onlineStates: onlinePayloads,
                bundle: bundleCopy,
                profile: profileCopy
            )
        }.value
    }

    private func refreshSleepExpertReport() async {
        guard let snap = currentSnapshot, let repo = repository else { return }
        let nightsCopy = allNightRows
        let workoutsCopy = workouts
        let nightRow = nightsCopy.first(where: { $0.bioDate == snap.bioDate })
        let profileCopy = PersonalProfileStore.current
        let bundleCopy = ExpertWeightsStore.current

        let report = await Task.detached(priority: .utility) { () -> SleepExpertReport in
            let recentReviews = (try? await repo.fetchRecentBodyReviews(limit: 20)) ?? []
            let onlinePayloads = (try? await repo.fetchAllExpertOnlinePayloads()) ?? [:]
            return ExpertsOrchestrator.evaluateSleepCouncil(
                snapshot: snap,
                nightRow: nightRow,
                allNights: nightsCopy,
                allWorkouts: workoutsCopy,
                recentReviews: recentReviews,
                onlineStates: onlinePayloads,
                bundle: bundleCopy,
                profile: profileCopy
            )
        }.value

        if currentSnapshot?.bioDate == snap.bioDate {
            currentSleepExpertReport = report
        }
    }

    // MARK: - OAuth, HealthKit & Sync Coordinator Wiring

    private func currentRedirectMode() -> OAuthRedirectMode {
        switch redirectPreference {
        case .cloudflareShim:
            let trimmed = cloudflareShimURLString.trimmingCharacters(in: .whitespacesAndNewlines)
            let url = URL(string: trimmed) ?? URL(string: Self.defaultShimURL)!
            return .cloudflareShim(redirectURL: url, callbackScheme: "coroslab")
        case .universalLink:
            let host = universalLinkHost.trimmingCharacters(in: .whitespacesAndNewlines)
            return .universalLink(host: host.isEmpty ? Self.defaultULHost : host, path: "/oauth/callback")
        }
    }

    private func rebuildOAuthServices() {
        guard let repo = repository else { return }
        let tm = OAuthTokenManager(redirectMode: currentRedirectMode())
        let client = CorosMCPClient(tokenManager: tm, repository: repo)
        #if canImport(HealthKit)
        let hk = healthKitManager ?? HealthKitManager()
        self.healthKitManager = hk
        let coord = SyncCoordinator(repository: repo, healthKitProvider: hk, mcpClient: client)
        #else
        let coord = SyncCoordinator(repository: repo, healthKitProvider: nil, mcpClient: client)
        #endif

        self.tokenManager = tm
        self.mcpClient = client
        self.syncCoordinator = coord

        #if canImport(UIKit) && !os(watchOS)
        Task {
            await coord.startObservingProtectedDataUnlock()
        }
        #endif
    }

    public func startCorosOAuthSignIn() async {
        syncBannerError = nil
        if tokenManager == nil { rebuildOAuthServices() }
        guard let tm = tokenManager else { return }

        do {
            let authReq = try await tm.prepareAuthorizationRequest()
            self.pendingOAuthRequest = authReq

            let anchor = OAuthPresentationAnchorProvider()
            self.authPresentationAnchor = anchor

            let callbackURL: URL = try await withCheckedThrowingContinuation { cont in
                let completion: @Sendable (URL?, (any Error)?) -> Void = { url, error in
                    if let error {
                        cont.resume(throwing: error)
                    } else if let url {
                        cont.resume(returning: url)
                    } else {
                        cont.resume(throwing: OAuthError.invalidServerResponse("Missing OAuth callback URL"))
                    }
                }
                let session: ASWebAuthenticationSession
                if #available(iOS 17.4, *) {
                    switch authReq.redirectMode {
                    case .cloudflareShim(_, let scheme):
                        session = ASWebAuthenticationSession(
                            url: authReq.authorizeURL,
                            callback: .customScheme(scheme),
                            completionHandler: completion
                        )
                    case .universalLink(let host, let path):
                        session = ASWebAuthenticationSession(
                            url: authReq.authorizeURL,
                            callback: .https(host: host, path: path),
                            completionHandler: completion
                        )
                    }
                } else {
                    let scheme: String
                    switch authReq.redirectMode {
                    case .cloudflareShim(_, let s): scheme = s
                    case .universalLink: scheme = "coroslab"
                    }
                    session = ASWebAuthenticationSession(
                        url: authReq.authorizeURL,
                        callbackURLScheme: scheme,
                        completionHandler: completion
                    )
                }
                session.presentationContextProvider = anchor
                session.prefersEphemeralWebBrowserSession = false
                self.activeAuthSession = session
                session.start()
            }

            try await completeOAuthCallback(url: callbackURL)
        } catch {
            let nsErr = error as NSError
            if nsErr.domain == ASWebAuthenticationSessionErrorDomain,
               nsErr.code == ASWebAuthenticationSessionError.canceledLogin.rawValue {
                return
            }
            self.syncBannerError = error.localizedDescription
        }
    }

    public func handleIncomingURL(_ url: URL) {
        Task {
            do {
                try await completeOAuthCallback(url: url)
            } catch {
                self.syncBannerError = error.localizedDescription
            }
        }
    }

    private func completeOAuthCallback(url: URL) async throws {
        guard let tm = tokenManager, let pending = pendingOAuthRequest else { return }
        guard let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            throw OAuthError.invalidServerResponse("Malformed OAuth redirect URL")
        }
        let items = comps.queryItems ?? []
        if let err = items.first(where: { $0.name == "error" })?.value {
            throw OAuthError.tokenExchangeFailed(400, err)
        }
        guard let code = items.first(where: { $0.name == "code" })?.value,
              let state = items.first(where: { $0.name == "state" })?.value else {
            throw OAuthError.invalidServerResponse("Missing code or state parameter in callback")
        }
        _ = try await tm.exchangeAuthorizationCode(code: code, returnedState: state, request: pending)
        self.pendingOAuthRequest = nil
        self.oauthAuthState = await tm.authState
        self.syncBannerError = nil
        await triggerManualSync()
    }

    public func signOutCoros() async {
        guard let tm = tokenManager else { return }
        do {
            try await tm.signOut()
            self.oauthAuthState = await tm.authState
            self.syncBannerError = nil
        } catch {
            self.syncBannerError = error.localizedDescription
        }
    }

    public func requestHealthKitAuthorization() async {
        #if canImport(HealthKit)
        guard HealthKitManager.isAvailable else {
            syncBannerError = "HealthKit is unavailable on this device."
            return
        }
        if healthKitManager == nil { rebuildOAuthServices() }
        guard let hk = healthKitManager else { return }
        do {
            let alreadyCompleted = await hk.hasCompletedAuthorizationRequest()
            if !alreadyCompleted {
                try await hk.requestAuthorization()
            }
            setHealthKitAuthorized(true)
            syncBannerError = nil
            try await registerHealthKitObservers()
            if alreadyCompleted {
                syncStatusSummary = "APPLE HEALTH OBSERVERS ACTIVE"
            }
        } catch {
            syncBannerError = error.localizedDescription
        }
        #endif
    }

    /// Checks iOS's persistent HealthKit authorization status and automatically wires up
    /// `HKObserverQuery` background delivery on every app launch without re-prompting.
    public func refreshHealthKitStatusAndRegisterObservers() async {
        #if canImport(HealthKit)
        guard HealthKitManager.isAvailable else { return }
        if healthKitManager == nil { rebuildOAuthServices() }
        guard let hk = healthKitManager else { return }

        let completed = await hk.hasCompletedAuthorizationRequest()
        setHealthKitAuthorized(completed)
        if completed && !hk.hasActiveObservers {
            try? await registerHealthKitObservers()
        }
        #endif
    }

    private func setHealthKitAuthorized(_ authorized: Bool) {
        healthKitAuthorized = authorized
        UserDefaults.standard.set(authorized, forKey: Self.healthKitAuthorizedKey)
    }

    #if canImport(HealthKit)
    private func registerHealthKitObservers() async throws {
        guard let hk = healthKitManager, let coord = syncCoordinator else { return }
        try await hk.registerBackgroundObservers { [weak self] kind, completion in
            let trigger: SyncTrigger
            switch kind {
            case .sleepAnalysis: trigger = .sleepObserver
            case .heartRate: trigger = .heartRateObserver
            case .workout: trigger = .workoutObserver
            }
            Task.detached {
                let outcome = await coord.handleObserverWake(trigger: trigger, completion: completion)
                await MainActor.run { [weak self] in
                    guard let self else { return }
                    Task {
                        await self.applySyncOutcome(outcome, showWarnings: false)
                    }
                }
            }
        }
    }
    #endif

    // MARK: - Foreground Lifecycle & Event-Driven Auto-Sync

    public func handleAppDidBecomeActive() async {
        await bootIfNeeded()
        await refreshHealthKitStatusAndRegisterObservers()

        guard !isAutomatedTestRun else { return }

        // Drain any HealthKit observer wakes deferred while the iPhone was locked.
        if let coord = syncCoordinator,
           let deferredOutcome = try? await coord.handleProtectedDataDidBecomeAvailable() {
            await applySyncOutcome(deferredOutcome, showWarnings: false)
            return
        }

        // Quiet safety-net catch-up on app open if it's been >= 30 min since last sync.
        let hasLiveSource = (oauthAuthState == .authenticated) || healthKitAuthorized
        let isStale: Bool
        if let last = lastSyncEpoch, last > 0 {
            isStale = Date().timeIntervalSince1970 - Double(last) >= 30 * 60
        } else {
            isStale = true
        }
        if hasLiveSource && isStale {
            await runForegroundAutoSync()
        }
    }

    private func runForegroundAutoSync() async {
        guard !isSyncing, let coord = syncCoordinator else { return }
        isSyncing = true
        do {
            let outcome = try await Task.detached(priority: .utility) {
                try await coord.runCoalescedSync(trigger: .foregroundAuto)
            }.value
            await applySyncOutcome(outcome, showWarnings: false)
        } catch {
            if let tm = tokenManager {
                self.oauthAuthState = await tm.authState
            }
        }
        isSyncing = false
    }

    public func triggerManualSync() async {
        guard !isSyncing, let coord = syncCoordinator else { return }
        isSyncing = true
        syncBannerError = nil
        syncStatusSummary = nil

        do {
            let outcome = try await Task.detached(priority: .utility) {
                try await coord.runCoalescedSync(trigger: .foregroundManual)
            }.value
            await applySyncOutcome(outcome, showWarnings: true)
        } catch {
            self.syncBannerError = error.localizedDescription
            if let tm = tokenManager {
                self.oauthAuthState = await tm.authState
            }
        }
        isSyncing = false
    }

    private func applySyncOutcome(_ outcome: SyncOutcome, showWarnings: Bool) async {
        guard let repo = repository else { return }

        if showWarnings && !outcome.warnings.isEmpty {
            syncBannerError = outcome.warnings.prefix(3).joined(separator: "\n")
        }

        var parts: [String] = []
        if outcome.mcpHRVUpserted > 0 { parts.append("\(outcome.mcpHRVUpserted) HRV") }
        if outcome.mcpStressUpserted > 0 { parts.append("\(outcome.mcpStressUpserted) STRESS") }
        if outcome.hkSleepBlocksUpserted > 0 { parts.append("\(outcome.hkSleepBlocksUpserted) SLEEP") }
        if outcome.hkHeartRateUpserted > 0 { parts.append("\(outcome.hkHeartRateUpserted) HR") }
        if outcome.mcpWorkoutsIngested > 0 { parts.append("\(outcome.mcpWorkoutsIngested) FIT") }
        if parts.isEmpty {
            if showWarnings {
                syncStatusSummary = outcome.warnings.isEmpty ? "SYNCED · UP TO DATE" : nil
            }
        } else {
            syncStatusSummary = "SYNCED · " + parts.joined(separator: " · ")
        }

        if let quota = try? await Task.detached(operation: {
            try await repo.remainingFitQuota(todayISO: CorosMCPClient.utcTodayISO())
        }).value {
            self.remainingFitQuota = quota
        }

        if let lastEpoch = try? await Task.detached(operation: {
            (try await repo.getSyncStateText(key: SyncCoordinator.lastMcpSyncKey)).flatMap(Int64.init)
        }).value {
            self.lastSyncEpoch = lastEpoch
            self.lastSyncDateText = Self.formatLastSyncEpoch(lastEpoch)
        }

        if let tm = tokenManager {
            self.oauthAuthState = await tm.authState
        }

        let hasNewData = outcome.hkSleepBlocksUpserted > 0
            || outcome.hkHeartRateUpserted > 0
            || outcome.mcpHRVUpserted > 0
            || outcome.mcpStressUpserted > 0
            || outcome.mcpWorkoutsIngested > 0
        if hasNewData || (showWarnings && outcome.status == .completed) {
            await reloadAfterSync()
        }
    }

    /// 1-tap Apple Health + COROS refresh wired directly from the Seesaw HR-waiting banner.
    public func syncHealthKitNow() async {
        if !healthKitAuthorized {
            await requestHealthKitAuthorization()
        }
        await triggerManualSync()
    }

    /// Handles one-shot `BGAppRefreshTask` retries scheduled when Apple Health delivered
    /// new sleep or workout data before COROS Cloud finished processing HRV or the .FIT file.
    public func runBackgroundRefresh() async -> Bool {
        await bootIfNeeded()
        guard let coord = syncCoordinator else { return false }
        do {
            let outcome = try await Task.detached(priority: .utility) {
                try await coord.runCoalescedSync(trigger: .backgroundRefresh)
            }.value
            await applySyncOutcome(outcome, showWarnings: false)
            return true
        } catch {
            return false
        }
    }

    private func reloadAfterSync() async {
        guard let repo = repository else { return }
        let fallbackDate = selectedBioDate
        let regCopy = registry
        let refreshed = await Task.detached(priority: .utility) {
            () -> (
                [DailyNightRow],
                [WorkoutSummaryRow],
                String?,
                Set<String>,
                PortfolioTrendsSummary,
                CyclingRecoveryResult?,
                DateSelectionPayload,
                String
            )? in
            guard let nights = try? await repo.fetchAllDailyNights(),
                  let workouts = try? await repo.fetchWorkouts() else {
                return nil
            }
            let latestRunId = try? await repo.mostRecentRunWorkoutId()
            let reviewedIds = (try? await repo.fetchReviewedWorkoutIds()) ?? []
            let targetDate = nights.last(where: { $0.hasMainSleep })?.bioDate ?? fallbackDate
            guard let selection = try? await Self.buildDateSelection(
                    bioDate: targetDate,
                    allNights: nights,
                    workouts: workouts,
                    registry: regCopy,
                    repository: repo
                  ) else {
                return nil
            }
            let portfolio = ActivityAnalyticsEngine.computePortfolioAndTrends(
                workouts: workouts.map(Self.mapToPortfolioInput),
                granularity: .quarter
            )
            let refEpoch = Self.computeReferenceEpoch(for: targetDate, allNights: nights, workouts: workouts)
            let rec = Self.computeActiveCyclingRecovery(workouts: workouts, referenceEpoch: refEpoch)
            return (nights, workouts, latestRunId, reviewedIds, portfolio, rec, selection, targetDate)
        }.value

        if let (nights, workouts, latestRunId, reviewedIds, portfolio, rec, selection, targetDate) = refreshed {
            self.allNightRows = nights
            self.workouts = workouts
            self.mostRecentRunWorkoutId = latestRunId
            self.reviewedWorkoutIds = reviewedIds
            self.portfolioSummary = portfolio
            self.activeCyclingRecovery = rec
            self.latestWornBioDate = targetDate
            self.selectedBioDate = targetDate
            self.currentSnapshot = selection.snapshot
            self.trail7Days = selection.trail7Days
            self.selectedIntraday = selection.intraday
            self.actogramDays = selection.actogramDays
            self.pdlmoHistory = nights.suffix(90).map { ($0.bioDate, $0.pdlmoHr) }
            self.causalGraphLive = selection.causalLive
            self.counterfactualRequest = selection.defaultCounterfactual
            self.counterfactualResponse = selection.counterfactualResponse
            self.causalGraphSimulated = selection.causalSimulated
            self.currentSleepExpertReport = selection.sleepExpertReport
        }
    }

    // MARK: - Snapshot & Analytics Assembly (Pure nonisolated)

    nonisolated private static func buildDateSelection(
        bioDate: String,
        allNights: [DailyNightRow],
        workouts: [WorkoutSummaryRow],
        registry: LockedModelRegistry,
        repository: CorosRepository
    ) async throws -> DateSelectionPayload {
        async let intradayTask = repository.fetchNightIntradayBundle(bioDate: bioDate)
        async let actogramTask = repository.fetchActogramRows(days: 21, endingAt: bioDate)
        async let recentReviewsTask = repository.fetchRecentBodyReviews(limit: 20)
        async let onlinePayloadsTask = repository.fetchAllExpertOnlinePayloads()

        let intraday = try? await intradayTask
        let actogram = (try? await actogramTask) ?? []
        let recentReviews = (try? await recentReviewsTask) ?? []
        let onlinePayloads = (try? await onlinePayloadsTask) ?? [:]

        guard let targetIdx = allNights.firstIndex(where: { $0.bioDate == bioDate }) else {
            let fallbackReq = CounterfactualRequest(
                onsetStress: 30.0,
                cyclingTrimp: 0.0,
                sleepDurationHr: 7.0,
                morningBaySwim: false,
                dimLights10PM: false
            )
            return DateSelectionPayload(
                selectedBioDate: bioDate,
                snapshot: nil,
                trail7Days: [],
                intraday: intraday,
                actogramDays: actogram,
                causalLive: nil,
                defaultCounterfactual: fallbackReq,
                counterfactualResponse: nil,
                causalSimulated: nil,
                sleepExpertReport: nil
            )
        }

        let targetRow = allNights[targetIdx]
        let snapshot = makeSnapshot(
            at: targetIdx,
            allNights: allNights,
            workouts: workouts,
            intraday: intraday,
            registry: registry
        )

        // Build 7-day fading trail ending on `bioDate`, skipping unworn days cleanly
        var trail: [EquilibriumVector] = []
        var cursor = targetIdx
        while cursor >= 0 && trail.count < 7 {
            let r = allNights[cursor]
            if r.hasMainSleep || cursor == targetIdx {
                let vec = makeEquilibriumVector(at: cursor, allNights: allNights, registry: registry)
                trail.append(vec)
            }
            cursor -= 1
        }
        trail.reverse()

        let hasMorningBaySwim = targetRow.lag0HasOpenWaterSwim || workouts.contains { w in
            w.subSport == "open_water_swim"
                && w.localDate == bioDate
                && (w.localStartHr.finiteOrNil ?? 8.0) < 12.0
        }

        let recentSlice = Array(allNights[max(0, targetIdx - 10)...targetIdx])
        let causalLive = CausalGraphEngine.evaluate(
            snapshot: snapshot,
            hasMorningBaySwim: hasMorningBaySwim,
            recentNights: recentSlice,
            recentWorkouts: workouts,
            counterfactual: nil,
            registry: registry
        )

        let defaultReq = makeDefaultCounterfactual(row: targetRow, snapshot: snapshot, allNights: allNights)
        let causalSim = CausalGraphEngine.evaluate(
            snapshot: snapshot,
            hasMorningBaySwim: defaultReq.morningBaySwim,
            recentNights: recentSlice,
            recentWorkouts: workouts,
            counterfactual: defaultReq,
            registry: registry
        )

        let sleepExpertReport = ExpertsOrchestrator.evaluateSleepCouncil(
            snapshot: snapshot,
            nightRow: targetRow,
            allNights: allNights,
            allWorkouts: workouts,
            recentReviews: recentReviews,
            onlineStates: onlinePayloads,
            bundle: ExpertWeightsStore.current,
            profile: PersonalProfileStore.current
        )

        return DateSelectionPayload(
            selectedBioDate: bioDate,
            snapshot: snapshot,
            trail7Days: trail,
            intraday: intraday,
            actogramDays: actogram,
            causalLive: causalLive,
            defaultCounterfactual: defaultReq,
            counterfactualResponse: causalSim.counterfactualResult,
            causalSimulated: causalSim,
            sleepExpertReport: sleepExpertReport
        )
    }

    nonisolated private static func makeEquilibriumVector(
        at index: Int,
        allNights: [DailyNightRow],
        registry: LockedModelRegistry
    ) -> EquilibriumVector {
        let row = allNights[index]
        let cycLag0 = row.cycleTrimpLag0.finiteOrNil ?? 0.0
        let lo = max(0, index - 2)
        let cyc72hMax = (lo...index)
            .compactMap { allNights[$0].cycleTrimpLag0.finiteOrNil }
            .max() ?? cycLag0

        return CrashAndForecastEngine.computeEquilibriumVector(
            bioDate: row.bioDate,
            onsetStress60m: row.onsetStress60mMean,
            inSleepStressMean: row.inSleepStressMean,
            hrvZscore28d: row.hrvZscore28d,
            hrvRmssdDiff7d: row.hrvRmssdDiff7d,
            hrDipSlopeFirst3h: row.hrDipSlopeFirst3h,
            nnHrBpm: row.nnHrBpm,
            isPostReturnWindow: row.isPostReturnWindow,
            cycleTrimpLag0: cycLag0,
            cycleTrimp72hMax: cyc72hMax,
            isStrainTrough: row.isStrainTrough,
            registry: registry
        )
    }

    nonisolated private static func makeSnapshot(
        at index: Int,
        allNights: [DailyNightRow],
        workouts: [WorkoutSummaryRow],
        intraday: NightIntradayBundle?,
        registry: LockedModelRegistry
    ) -> DailyStateSnapshot {
        let row = allNights[index]

        // Single-source-of-truth overnight HR reconciliation:
        // If intraday has valid HR points inside the sleep window while any Gold HR/Seesaw column is nil,
        // compute from the EXACT same HR/HRV arrays that render the Seesaw chart so they can NEVER contradict!
        let resolvedStart = row.mainStartUtc
            ?? intraday?.sleepSegments.filter { $0.segmentType == "main" }.map(\.startUtcEpoch).min()
            ?? intraday?.sleepStageBlocks.filter(\.isStagedBlock).map(\.startUtcEpoch).min()
            ?? intraday?.overnightHR.first?.tsUtcEpoch
        let resolvedEnd = row.mainEndUtc
            ?? intraday?.sleepSegments.filter { $0.segmentType == "main" }.map(\.endUtcEpoch).max()
            ?? intraday?.sleepStageBlocks.filter(\.isStagedBlock).map(\.endUtcEpoch).max()
            ?? intraday?.overnightHR.last?.tsUtcEpoch

        var effNnHr = row.nnHrBpm.finiteOrNil
        var effDip3h = row.hrDipSlopeFirst3h.finiteOrNil
        var effLemurs = row.lemursNadirBinPct.finiteOrNil
        var effAntiphase = row.hrHrvAntiphaseR.finiteOrNil

        if let s = resolvedStart, let e = resolvedEnd, e > s,
           let bundle = intraday,
           (effNnHr == nil || effDip3h == nil || effLemurs == nil || effAntiphase == nil) {
            let mainSegs = bundle.sleepSegments.filter { $0.segmentType == "main" }
            let unified = SleepPhysicsEngine.computeUnifiedOvernightMetrics(
                hrSamples: bundle.overnightHR,
                hrvSamples: bundle.overnightHRV,
                mainStartUtc: s,
                mainEndUtc: e,
                mainSegments: mainSegs.isEmpty ? nil : mainSegs
            )
            effNnHr = effNnHr ?? unified.nnHrResult.nnHrBpm
            effDip3h = effDip3h ?? unified.hrDipSlopeFirst3h
            effLemurs = effLemurs ?? unified.lemursNadirBinPct
            effAntiphase = effAntiphase ?? unified.hrHrvAntiphaseR
        }

        let cycLag0 = row.cycleTrimpLag0.finiteOrNil ?? 0.0
        let lo3 = max(0, index - 2)
        let cyc72hMax = (lo3...index)
            .compactMap { allNights[$0].cycleTrimpLag0.finiteOrNil }
            .max() ?? cycLag0

        let eq = CrashAndForecastEngine.computeEquilibriumVector(
            bioDate: row.bioDate,
            onsetStress60m: row.onsetStress60mMean,
            inSleepStressMean: row.inSleepStressMean,
            hrvZscore28d: row.hrvZscore28d,
            hrvRmssdDiff7d: row.hrvRmssdDiff7d,
            hrDipSlopeFirst3h: effDip3h,
            nnHrBpm: effNnHr,
            isPostReturnWindow: row.isPostReturnWindow,
            cycleTrimpLag0: cycLag0,
            cycleTrimp72hMax: cyc72hMax,
            isStrainTrough: row.isStrainTrough,
            registry: registry
        )

        // Prior worn night NN-HR & 7-day rolling NN-HR for tonight floor forecast
        let priorNights = allNights[..<index].filter { $0.nnHrBpm.finiteOrNil != nil }
        let prevNnHr = effNnHr ?? priorNights.last?.nnHrBpm.finiteOrNil
        let roll7Vals = allNights[max(0, index - 6)...index].compactMap { $0.nnHrBpm.finiteOrNil }
        let nnHrRoll7 = roll7Vals.isEmpty ? effNnHr : (roll7Vals.reduce(0, +) / Double(roll7Vals.count))

        let forecast = CrashAndForecastEngine.forecastTonightNnHr(
            prevNnHr: prevNnHr,
            nnHrRoll7: nnHrRoll7,
            lag0ActiveHr: row.lag0TrimmedActiveHr,
            cycleTrimpLag0: cycLag0,
            isPostReturn: row.isPostReturnWindow,
            onsetStress60m: row.onsetStress60mMean,
            registry: registry
        )

        let lastHighCycleEnd = workouts.first { w in
            w.subSport == "road_cycling"
                && (w.trimpExp.finiteOrNil ?? 0.0) >= 140.0
                && w.localDate <= row.bioDate
        }?.endUtcEpoch

        let verdict = CrashAndForecastEngine.makeVerdictLine(
            equilibrium: eq,
            nnHrBpm: effNnHr,
            hrvMeanMs: row.inSleepHrvMean.finiteOrNil,
            onsetStress60m: row.onsetStress60mMean.finiteOrNil,
            mainStartUtc: resolvedStart,
            tzOffsetMin: row.tzOffsetMin,
            lateRemMin: row.lateC3C5RemMin.finiteOrNil,
            hrvRmssdDiff7d: row.hrvRmssdDiff7d,
            isPostReturnWindow: row.isPostReturnWindow,
            daysSinceReturn: row.daysSinceReturn,
            cycleTrimp72hMax: cyc72hMax
        )
        let seesawVerdict = CrashAndForecastEngine.makeSeesawVerdictLine(
            antiphaseR: effAntiphase,
            nnHrBpm: effNnHr
        )

        let deep = row.deepMin.finiteOrNil
            ?? ((row.mainSleepAsleepMin.finiteOrNil != nil && row.deepPct.finiteOrNil != nil)
                ? (row.mainSleepAsleepMin! * row.deepPct! / 100.0) : nil)
        let light = row.lightMin.finiteOrNil
            ?? ((row.mainSleepAsleepMin.finiteOrNil != nil && row.lightPct.finiteOrNil != nil)
                ? (row.mainSleepAsleepMin! * row.lightPct! / 100.0) : nil)
        let rem = row.remMin.finiteOrNil
            ?? ((row.mainSleepAsleepMin.finiteOrNil != nil && row.remPct.finiteOrNil != nil)
                ? (row.mainSleepAsleepMin! * row.remPct! / 100.0) : nil)

        return DailyStateSnapshot(
            bioDate: row.bioDate,
            hasMainSleep: row.hasMainSleep,
            mainStartUtcEpoch: resolvedStart,
            mainEndUtcEpoch: resolvedEnd,
            tzOffsetMin: row.tzOffsetMin,
            asleepMin: row.mainSleepAsleepMin.finiteOrNil,
            deepMin: deep.finiteOrNil,
            lightMin: light.finiteOrNil,
            remMin: rem.finiteOrNil,
            awakeMin: (row.awakeMin ?? row.awakeBlockMin).finiteOrNil,
            lateC3C5RemMin: row.lateC3C5RemMin.finiteOrNil,
            nnHrBpm: effNnHr,
            isBelow50Floor: (effNnHr ?? .infinity) < 50.0,
            hrvMeanMs: row.inSleepHrvMean.finiteOrNil,
            hrvZscore28d: row.hrvZscore28d.finiteOrNil,
            hrvRmssdDiff7d: row.hrvRmssdDiff7d.finiteOrNil,
            hrDipSlopeFirst3h: effDip3h,
            hrHrvAntiphaseR: effAntiphase,
            lemursNadirBinPct: effLemurs,
            onsetStress60mMean: row.onsetStress60mMean.finiteOrNil,
            inSleepStressMean: row.inSleepStressMean.finiteOrNil,
            markovEntropyRate: row.markovEntropyRate.finiteOrNil,
            sleepDebt3dMin: row.sleepDebt3dMin.finiteOrNil,
            pdlmoHr: row.pdlmoHr.finiteOrNil,
            absMistimingHr: row.absMistimingHr.finiteOrNil,
            isTravelAway: row.isTravelAway,
            isPostReturnWindow: row.isPostReturnWindow,
            daysSinceReturn: row.daysSinceReturn,
            isStrainTrough: row.isStrainTrough,
            hasNap: row.hasNap,
            napTotalMin: row.napTotalMin.finiteOrNil,
            cycleTrimpLag0: cycLag0,
            cycleTrimp72hMax: cyc72hMax,
            lastHighTrimpCycleEndUtc: lastHighCycleEnd,
            tonightFloorForecastBpm: forecast.predictedBpm.finiteOrNil,
            tonightFloorBandBpm: forecast.bandBpm.finiteOrNil ?? 2.33,
            equilibrium: eq,
            verdictLine: verdict,
            seesawVerdictLine: seesawVerdict
        )
    }

    nonisolated private static func makeDefaultCounterfactual(
        row: DailyNightRow,
        snapshot: DailyStateSnapshot,
        allNights: [DailyNightRow]
    ) -> CounterfactualRequest {
        let idx = allNights.firstIndex(where: { $0.bioDate == row.bioDate }) ?? 0
        let roll7Vals = allNights[max(0, idx - 6)...idx].compactMap { $0.nnHrBpm.finiteOrNil }
        let roll7 = roll7Vals.isEmpty ? 48.73 : (roll7Vals.reduce(0, +) / Double(roll7Vals.count))
        let priorTrimp = idx > 0 ? (allNights[idx - 1].dailyTrimp.finiteOrNil ?? allNights[idx - 1].lag0TrimpClean.finiteOrNil ?? 0.0) : 0.0

        let baseOnset = snapshot.onsetStress60mMean ?? 30.0
        let baseSleepHr = max(4.0, min(10.0, (snapshot.asleepMin ?? 400.0) / 60.0))
        let baseCycle = max(snapshot.cycleTrimpLag0, snapshot.cycleTrimp72hMax)

        return CounterfactualRequest(
            onsetStress: baseOnset,
            cyclingTrimp: baseCycle,
            sleepDurationHr: baseSleepHr,
            morningBaySwim: row.lag0HasOpenWaterSwim,
            dimLights10PM: false,
            basePrevNnHr: snapshot.nnHrBpm ?? 48.75,
            baseNnHrRoll7: roll7,
            baseLag0ActiveHr: row.lag0TrimmedActiveHr.finiteOrNil ?? 0.0,
            baseOnsetStress: baseOnset,
            baseInSleepStress: snapshot.inSleepStressMean ?? 19.0,
            baseHrvZscore28d: snapshot.hrvZscore28d ?? 0.0,
            baseSleepDebt3dMin: snapshot.sleepDebt3dMin ?? 120.0,
            baseSleepDurationHr: baseSleepHr,
            baseCyclingTrimp: baseCycle,
            isPostReturnWindow: snapshot.isPostReturnWindow,
            priorDayTrimp: max(priorTrimp, row.dailyTrimp.finiteOrNil ?? 0.0)
        )
    }

    nonisolated private static func mapToPortfolioInput(_ w: WorkoutSummaryRow) -> PortfolioWorkoutInput {
        let sub = SportSubType(rawValue: w.subSport) ?? .other
        let z12 = w.z1Z2Sec.finiteOrNil ?? 0.0
        let z3 = w.z3Sec.finiteOrNil ?? 0.0
        let z45 = w.z4Z5Sec.finiteOrNil ?? 0.0
        let distM = w.distanceM.finiteOrNil
        let gradePct: Double? = (distM != nil && distM! > 100.0 && w.totalAscentM.finiteOrNil != nil)
            ? (100.0 * w.totalAscentM! / distM!).finiteOrNil
            : nil

        return PortfolioWorkoutInput(
            workoutId: w.workoutId,
            localDate: w.localDate,
            subSport: sub,
            durationSec: w.durationSec,
            distanceM: distM,
            totalAscentM: w.totalAscentM,
            trimpExp: w.trimpExp,
            avgHrBpm: w.avgHrBpm,
            z1Sec: z12 * 0.5,
            z2Sec: z12 * 0.5,
            z3Sec: z3,
            z4Sec: z45 * 0.7,
            z5Sec: z45 * 0.3,
            gctMeanMs: w.gctMeanMs ?? w.avgStanceTimeMs,
            kVertMorinMeanS2: w.kVertMorinMean,
            kVertObsMeanS2: w.kVertObsMean,
            cadenceSpmMean: w.cadenceSpmMean ?? w.avgCadence.map { $0 < 120 ? $0 * 2.0 : $0 },
            runSpeedMeanMps: w.avgSpeedMps,
            runGradeMeanPct: gradePct,
            swimEffRaw: w.swimEffTempAdj ?? w.efficiencyFactor,
            swimWaterTempC: w.swimWaterTempC ?? w.minRecordTempC ?? w.avgTempC,
            swimDpsMPerCycle: w.swimDpsMPerCycle,
            cycleEffRaw: w.cycleEffElevAdj ?? w.efficiencyFactor
        )
    }

    nonisolated private static func computeReferenceEpoch(
        for targetDate: String,
        allNights: [DailyNightRow],
        workouts: [WorkoutSummaryRow]
    ) -> Int64 {
        if let row = allNights.first(where: { $0.bioDate == targetDate }), let endUtc = row.mainEndUtc {
            return endUtc
        }
        return workouts.first?.endUtcEpoch ?? Int64(Date().timeIntervalSince1970)
    }

    nonisolated private static func computeActiveCyclingRecovery(
        workouts: [WorkoutSummaryRow],
        referenceEpoch: Int64
    ) -> CyclingRecoveryResult? {
        for w in workouts where w.subSport == "road_cycling" {
            guard let trimp = w.trimpExp.finiteOrNil, trimp >= 140.0 else { continue }
            guard w.endUtcEpoch <= referenceEpoch else { continue }
            let result = ActivityAnalyticsEngine.computeCyclingRecovery(
                trimp: trimp,
                endUtcEpoch: w.endUtcEpoch,
                nowEpoch: referenceEpoch
            )
            if result.isRecoveryActive {
                return result
            }
            break
        }
        return nil
    }

    private static func formatLastSyncEpoch(_ epoch: Int64?) -> String {
        guard let epoch, epoch > 0 else { return "SEED ARCHIVE" }
        let dt = Date(timeIntervalSince1970: Double(epoch))
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM dd · HH:mm"
        return fmt.string(from: dt).uppercased()
    }
}

// MARK: - ASWebAuthenticationSession Presentation Anchor

@MainActor
private final class OAuthPresentationAnchorProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        #if canImport(UIKit)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let keyWindow = scenes.flatMap(\.windows).first(where: \.isKeyWindow) {
            return keyWindow
        }
        if let firstScene = scenes.first {
            return ASPresentationAnchor(windowScene: firstScene)
        }
        return ASPresentationAnchor()
        #else
        return ASPresentationAnchor()
        #endif
    }
}
