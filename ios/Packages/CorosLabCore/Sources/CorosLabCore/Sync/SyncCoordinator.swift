import Foundation
#if canImport(UIKit)
import UIKit
#endif
#if canImport(BackgroundTasks)
import BackgroundTasks
#endif

// MARK: - Sync State Machine Types

public enum SyncTrigger: String, Codable, Sendable, CaseIterable {
    case sleepObserver = "sleep_observer"
    case workoutObserver = "workout_observer"
    case heartRateObserver = "hr_observer"
    case backgroundRefresh = "bg_app_refresh"
    case foregroundAuto = "foreground_auto"
    case foregroundManual = "foreground_manual"
    case protectedDataAvailable = "protected_data_available"
}

public enum SyncStatus: String, Codable, Sendable, Equatable {
    case completed
    case partialHkOnly = "partial_hk_only"
    case deferredLocked = "deferred_locked"
    case failed
}

public struct SyncOutcome: Sendable, Equatable {
    public let trigger: SyncTrigger
    public let status: SyncStatus
    public let hkSleepBlocksUpserted: Int
    public let hkHeartRateUpserted: Int
    public let mcpHRVUpserted: Int
    public let mcpStressUpserted: Int
    public let mcpWorkoutsIngested: Int
    public let partialHkOnlyBioDates: [String]
    public let warnings: [String]
    public let parserNotes: [String]

    public init(
        trigger: SyncTrigger,
        status: SyncStatus,
        hkSleepBlocksUpserted: Int = 0,
        hkHeartRateUpserted: Int = 0,
        mcpHRVUpserted: Int = 0,
        mcpStressUpserted: Int = 0,
        mcpWorkoutsIngested: Int = 0,
        partialHkOnlyBioDates: [String] = [],
        warnings: [String] = [],
        parserNotes: [String] = []
    ) {
        self.trigger = trigger
        self.status = status
        self.hkSleepBlocksUpserted = hkSleepBlocksUpserted
        self.hkHeartRateUpserted = hkHeartRateUpserted
        self.mcpHRVUpserted = mcpHRVUpserted
        self.mcpStressUpserted = mcpStressUpserted
        self.mcpWorkoutsIngested = mcpWorkoutsIngested
        self.partialHkOnlyBioDates = partialHkOnlyBioDates
        self.warnings = warnings
        self.parserNotes = parserNotes
    }
}

// MARK: - Platform Abstractions (Protected Data & BGAppRefreshTask)

public protocol ProtectedDataAvailabilityProvider: Sendable {
    func isProtectedDataAvailable() async -> Bool
}

public struct DefaultProtectedDataProvider: ProtectedDataAvailabilityProvider, Sendable {
    public init() {}

    public func isProtectedDataAvailable() async -> Bool {
        #if canImport(UIKit) && !os(watchOS)
        return await MainActor.run {
            UIApplication.shared.isProtectedDataAvailable
        }
        #else
        return true
        #endif
    }
}

public protocol BackgroundRefreshScheduler: Sendable {
    func scheduleRefresh(identifier: String, earliestDelaySeconds: TimeInterval) throws
}

public struct DefaultBackgroundRefreshScheduler: BackgroundRefreshScheduler, Sendable {
    public init() {}

    public func scheduleRefresh(identifier: String, earliestDelaySeconds: TimeInterval) throws {
        #if canImport(BackgroundTasks) && os(iOS)
        let req = BGAppRefreshTaskRequest(identifier: identifier)
        req.earliestBeginDate = Date(timeIntervalSinceNow: earliestDelaySeconds)
        try BGTaskScheduler.shared.submit(req)
        #endif
    }
}

public protocol PendingSyncFlagStore: Sendable {
    func recordPendingTrigger(_ trigger: SyncTrigger)
    func drainPendingTriggers() -> [SyncTrigger]
    func hasPendingTriggers() -> Bool
}

public final class UserDefaultsPendingSyncStore: PendingSyncFlagStore, @unchecked Sendable {
    private let defaults: UserDefaults
    private let key: String
    private let lock = NSLock()

    public init(defaults: UserDefaults = .standard, key: String = "coroslab.pendingSyncTriggers") {
        self.defaults = defaults
        self.key = key
    }

    public func recordPendingTrigger(_ trigger: SyncTrigger) {
        lock.lock()
        defer { lock.unlock() }
        var existing = Set(defaults.stringArray(forKey: key) ?? [])
        existing.insert(trigger.rawValue)
        defaults.set(Array(existing).sorted(), forKey: key)
    }

    public func drainPendingTriggers() -> [SyncTrigger] {
        lock.lock()
        defer { lock.unlock() }
        let raw = defaults.stringArray(forKey: key) ?? []
        defaults.removeObject(forKey: key)
        return raw.compactMap(SyncTrigger.init(rawValue:))
    }

    public func hasPendingTriggers() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return !(defaults.stringArray(forKey: key) ?? []).isEmpty
    }
}

// MARK: - SyncCoordinator Actor (Section 2.6 Exact State Machine)

/// Orchestrates dual-source HealthKit -> COROS MCP incremental synchronization.
///
/// Hard invariants (Section 2.6):
/// 1. Coalesces simultaneous observer wakeups onto a single in-flight sync task.
/// 2. ALWAYS invokes every `HKObserverQueryCompletionHandler` inside `defer`.
/// 3. Handles locked-device (`isProtectedDataAvailable == false`) via `PendingSyncFlagStore`
///    + `protectedDataDidBecomeAvailableNotification` re-entry.
/// 4. Persists `HKQueryAnchor` blobs in `sync_state` ONLY AFTER SQLite commit succeeds.
/// 5. Detects `partial_hk_only` bio_dates (HealthKit arrived before COROS Cloud MCP HRV/stress)
///    and schedules a single `+15 min` `BGAppRefreshTask` retry.
public actor SyncCoordinator {
    public static let bgAppRefreshTaskIdentifier = "com.coroslab.app.refresh"
    public static let sleepAnchorKey = "hk_anchor_sleep_analysis"
    public static let hrAnchorKey = "hk_anchor_heart_rate"
    public static let workoutAnchorKey = "hk_anchor_workout"
    public static let lastMcpSyncKey = "last_mcp_sync_utc"

    private let repository: CorosRepository
    private let healthKitProvider: (any HealthKitDeltaProvider)?
    private let mcpClient: CorosMCPClient?
    private let protectedDataProvider: any ProtectedDataAvailabilityProvider
    private let bgScheduler: any BackgroundRefreshScheduler
    private let pendingStore: any PendingSyncFlagStore
    private let nowProvider: @Sendable () -> Date

    private var inFlightSync: Task<SyncOutcome, any Error>?
    private var unlockObserverToken: (any NSObjectProtocol)?

    public init(
        repository: CorosRepository,
        healthKitProvider: (any HealthKitDeltaProvider)? = nil,
        mcpClient: CorosMCPClient? = nil,
        protectedDataProvider: any ProtectedDataAvailabilityProvider = DefaultProtectedDataProvider(),
        bgScheduler: any BackgroundRefreshScheduler = DefaultBackgroundRefreshScheduler(),
        pendingStore: any PendingSyncFlagStore = UserDefaultsPendingSyncStore(),
        nowProvider: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.repository = repository
        self.healthKitProvider = healthKitProvider
        self.mcpClient = mcpClient
        self.protectedDataProvider = protectedDataProvider
        self.bgScheduler = bgScheduler
        self.pendingStore = pendingStore
        self.nowProvider = nowProvider
    }

    #if canImport(UIKit) && !os(watchOS)
    /// Subscribes to `UIApplication.protectedDataDidBecomeAvailableNotification` to automatically
    /// drain any locked-device deferred HealthKit syncs the moment the user unlocks their iPhone.
    public func startObservingProtectedDataUnlock() {
        guard unlockObserverToken == nil else { return }
        unlockObserverToken = NotificationCenter.default.addObserver(
            forName: UIApplication.protectedDataDidBecomeAvailableNotification,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            guard let self else { return }
            Task {
                _ = try? await self.handleProtectedDataDidBecomeAvailable()
            }
        }
    }
    #endif

    /// Entry point for `HKObserverQuery` wakeups.
    /// GUARANTEES `completion()` is executed inside `defer` on EVERY path (locked, error, or coalesced).
    public func handleObserverWake(
        trigger: SyncTrigger,
        completion: @escaping @Sendable () -> Void
    ) async -> SyncOutcome {
        defer { completion() }

        let unlocked = await protectedDataProvider.isProtectedDataAvailable()
        guard unlocked else {
            pendingStore.recordPendingTrigger(trigger)
            return SyncOutcome(trigger: trigger, status: .deferredLocked)
        }

        do {
            return try await runCoalescedSync(trigger: trigger)
        } catch {
            return SyncOutcome(
                trigger: trigger,
                status: .failed,
                warnings: [error.localizedDescription]
            )
        }
    }

    /// Re-enters Phase 1 when `protectedDataDidBecomeAvailableNotification` fires.
    public func handleProtectedDataDidBecomeAvailable() async throws -> SyncOutcome? {
        let pending = pendingStore.drainPendingTriggers()
        guard !pending.isEmpty else { return nil }
        let effectiveTrigger: SyncTrigger = pending.contains(.workoutObserver)
            ? .workoutObserver
            : .protectedDataAvailable
        return try await runCoalescedSync(trigger: effectiveTrigger)
    }

    /// Coalesces simultaneous sync triggers onto one single-flight `Task`.
    public func runCoalescedSync(trigger: SyncTrigger) async throws -> SyncOutcome {
        if let existing = inFlightSync {
            return try await existing.value
        }

        let task = Task<SyncOutcome, any Error> {
            try await self.executePipeline(trigger: trigger)
        }
        inFlightSync = task
        do {
            let result = try await task.value
            inFlightSync = nil
            return result
        } catch {
            inFlightSync = nil
            throw error
        }
    }

    // MARK: - 3-Phase Sync Pipeline

    private func executePipeline(trigger: SyncTrigger) async throws -> SyncOutcome {
        var warnings: [String] = []
        var parserNotes: [String] = []
        var hkSleepCount = 0
        var hkHRCount = 0
        var hkWorkoutCount = 0
        var hkLatestWorkoutEndEpoch: Int64?
        var hkTouchedBioDates: Set<String> = []

        // PHASE 1: HealthKit Anchored Delta Pull
        if let hk = healthKitProvider {
            let sleepAnchor = try await repository.getSyncStateBlob(key: Self.sleepAnchorKey)
            let hrAnchor = try await repository.getSyncStateBlob(key: Self.hrAnchorKey)
            let workoutAnchor = try await repository.getSyncStateBlob(key: Self.workoutAnchorKey)

            let delta = try await hk.fetchAnchoredDeltas(
                sleepAnchorData: sleepAnchor,
                heartRateAnchorData: hrAnchor,
                workoutAnchorData: workoutAnchor
            )
            warnings.append(contentsOf: delta.warnings)

            let resolvedBlocks = HealthKitSleepNormalization.resolveStagedOverlaps(delta.sleepBlocks)
            if !resolvedBlocks.isEmpty {
                try await repository.upsertSleepStageBlocks(resolvedBlocks)
                hkSleepCount = resolvedBlocks.count
                for b in resolvedBlocks { hkTouchedBioDates.insert(b.bioDate) }
            }
            if !delta.heartRateSamples.isEmpty {
                try await repository.upsertIntradayHR(delta.heartRateSamples)
                hkHRCount = delta.heartRateSamples.count
                for s in delta.heartRateSamples {
                    if let bd = s.bioDate { hkTouchedBioDates.insert(bd) }
                }
            }
            hkWorkoutCount = delta.newWorkoutCount
            hkLatestWorkoutEndEpoch = delta.latestWorkoutEndEpoch

            // Persist new HKQueryAnchors ONLY AFTER SQLite upserts succeed!
            if let a = delta.sleepAnchorData {
                try await repository.setSyncState(key: Self.sleepAnchorKey, blob: a)
            }
            if let a = delta.heartRateAnchorData {
                try await repository.setSyncState(key: Self.hrAnchorKey, blob: a)
            }
            if let a = delta.workoutAnchorData {
                try await repository.setSyncState(key: Self.workoutAnchorKey, blob: a)
            }

            // Backfill recent 7d Apple Health HR on manual sync or whenever recent sleep nights still lack overnight HR
            let seedCutoff = PersonalProfileStore.current.seedCutoffBioDate
            let missingHrDates = (try? await repository.fetchRecentNightsMissingOvernightHR(sinceBioDate: seedCutoff)) ?? []
            if trigger == .foregroundManual || !missingHrDates.isEmpty {
                let backfilled = (try? await hk.fetchRecentHeartRateSamples(days: 7)) ?? []
                if !backfilled.isEmpty {
                    try await repository.upsertIntradayHR(backfilled)
                    hkHRCount = max(hkHRCount, backfilled.count)
                    for s in backfilled {
                        if let bd = s.bioDate { hkTouchedBioDates.insert(bd) }
                    }
                    hkTouchedBioDates.formUnion(missingHrDates)
                }
            }
        }

        // PHASE 2: COROS MCP Delta Pull
        var mcpHrvCount = 0
        var mcpStressCount = 0
        var mcpWorkoutsIngested = 0
        var mcpSyncedHrvDates: Set<String> = []
        var mcpSucceeded = false
        var mcpWindowDates: [String] = []

        if let mcp = mcpClient {
            let isObserverWake = (trigger == .sleepObserver || trigger == .workoutObserver || trigger == .heartRateObserver)
            let hasNewHkCorosData = (hkSleepCount > 0 || hkHRCount > 0 || hkWorkoutCount > 0)
            var skipRedundantObserverMcp = false
            if isObserverWake && !hasNewHkCorosData {
                if let lastStr = try? await repository.getSyncStateText(key: Self.lastMcpSyncKey),
                   let lastEpoch = TimeInterval(lastStr),
                   nowProvider().timeIntervalSince1970 - lastEpoch < 10 * 60 {
                    skipRedundantObserverMcp = true
                }
            }

            if !skipRedundantObserverMcp {
            let (startISO, endISO) = await computeDirtyDateWindow(trigger: trigger)
            mcpWindowDates = Self.enumerateISODates(from: startISO, to: endISO)
            var anyStreamSucceeded = false
            var stressSamplesForTz: [IntradayStressSample] = []
            var hrvSamplesForTz: [IntradayHRVSample] = []

            // 1. Intraday 5-min Stress
            do {
                let stressRes = try await mcp.fetchStressTimeSeries(startISO: startISO, endISO: endISO)
                parserNotes.append(contentsOf: stressRes.driftWarnings)
                stressSamplesForTz = stressRes.samples
                if !stressRes.samples.isEmpty {
                    try await repository.upsertIntradayStress(stressRes.samples)
                    mcpStressCount = stressRes.samples.count
                }
                anyStreamSucceeded = true
            } catch {
                warnings.append("Stress sync: \(error.localizedDescription)")
            }

            // 2. 10-min Overnight HRV
            do {
                let hrvRes = try await mcp.fetchSleepHrv(startISO: startISO, endISO: endISO)
                parserNotes.append(contentsOf: hrvRes.driftWarnings)
                hrvSamplesForTz = hrvRes.samples
                if !hrvRes.samples.isEmpty {
                    try await repository.upsertIntradayHRV(hrvRes.samples)
                    mcpHrvCount = hrvRes.samples.count
                    for s in hrvRes.samples {
                        if let wd = s.corosWakeDate { mcpSyncedHrvDates.insert(wd) }
                    }
                }
                anyStreamSucceeded = true
            } catch {
                warnings.append("HRV sync: \(error.localizedDescription)")
            }

            // 3. Sleep Overview & Naps
            do {
                let tzResolver = CorosTextParsers.makeObservedTimezoneResolver(
                    stress: stressSamplesForTz,
                    hrv: hrvSamplesForTz
                )
                let sleepRes = try await mcp.fetchSleepOverview(
                    startISO: startISO,
                    endISO: endISO,
                    tzOffsetResolver: tzResolver
                )
                parserNotes.append(contentsOf: sleepRes.driftWarnings)
                if !sleepRes.segments.isEmpty {
                    try await repository.upsertSleepSegments(sleepRes.segments)
                }
                let realSummaries = sleepRes.summaries.filter { !sleepRes.placeholderDates.contains($0.bioDate) }
                if !realSummaries.isEmpty {
                    try await repository.upsertSleepDailySummary(realSummaries)
                    for s in realSummaries { mcpSyncedHrvDates.insert(s.bioDate) }
                }
                anyStreamSucceeded = true
            } catch {
                warnings.append("Sleep sync: \(error.localizedDescription)")
            }

            // 3b. Daily Health Data (explicit Sleep HR: Min fallback for FLOOR BPM when 3-min Apple Health HR hasn't arrived yet)
            if await mcp.hasLiveTool(matching: "queryDailyHealthData") {
                do {
                    let dhRes = try await mcp.fetchDailyHealth(days: 7)
                    parserNotes.append(contentsOf: dhRes.driftWarnings)
                    if !dhRes.records.isEmpty {
                        try await repository.upsertDailyHealth(dhRes.records)
                    }
                    if !dhRes.sleepEnrichments.isEmpty {
                        try await repository.applySleepDailyEnrichments(dhRes.sleepEnrichments)
                        for d in dhRes.sleepEnrichments.keys {
                            mcpSyncedHrvDates.insert(d)
                        }
                    }
                    anyStreamSucceeded = true
                } catch {
                    parserNotes.append("Daily health sync skipped: \(error.localizedDescription)")
                }
            }

            // 4. Training Load Assessment (optional EvoLab metadata; skip cleanly if server removed it)
            if await mcp.hasLiveTool(matching: "queryTrainingLoadAssessment") {
                do {
                    let tlRes = try await mcp.fetchTrainingLoad(days: 14)
                    parserNotes.append(contentsOf: tlRes.driftWarnings)
                    if !tlRes.records.isEmpty {
                        try await repository.upsertTrainingLoad(tlRes.records)
                    }
                    anyStreamSucceeded = true
                } catch {
                    parserNotes.append("Load sync skipped: \(error.localizedDescription)")
                }
            }

            // 5. Current Recovery Snapshot (deprecated on COROS Build2.11.15; skip cleanly if absent)
            if await mcp.hasLiveTool(matching: "queryRecoveryStatus") {
                do {
                    let recRes = try await mcp.fetchRecoveryStatus(calendarDate: endISO)
                    parserNotes.append(contentsOf: recRes.driftWarnings)
                    if recRes.recoveryPct != nil || recRes.recoveryLevel != nil {
                        try await repository.upsertTrainingLoad([
                            TrainingLoadDailyRecord(
                                calendarDate: recRes.calendarDate,
                                recoveryPct: recRes.recoveryPct,
                                recoveryLevel: recRes.recoveryLevel,
                                estFullRecoveryHr: recRes.estFullRecoveryHr,
                                source: "mcp_live"
                            ),
                        ])
                    }
                    anyStreamSucceeded = true
                } catch {
                    parserNotes.append("Recovery sync skipped: \(error.localizedDescription)")
                }
            }

            // 6. Activities & Missing 1-Hz .FIT Downloads
            let shouldCheckWorkouts = (trigger == .workoutObserver)
                || (trigger == .foregroundManual)
                || (trigger == .foregroundAuto)
                || (trigger == .backgroundRefresh)
                || (hkWorkoutCount > 0)

            if shouldCheckWorkouts {
                do {
                    let actRes = try await mcp.fetchSportRecords(startISO: startISO, endISO: endISO)
                    parserNotes.append(contentsOf: actRes.driftWarnings)
                    let registry = try await repository.fetchModelRegistry()
                    anyStreamSucceeded = true

                    for act in actRes.activities {
                        guard let sportCode = act.sportTypeCode else { continue }
                        if try await repository.hasWorkout(id: act.workoutId) {
                            continue
                        }
                        do {
                            if let fitDl = try await mcp.downloadFitFileIfNeeded(
                                labelId: act.workoutId,
                                sportType: sportCode
                            ) {
                                let decoded = try CorosFitDecoder.decode(fitDl.fitBytes)
                                let series = decoded.makeTelemetry1HzSeries()
                                let gps = decoded.makeGPSPolyline()
                                let upsert = decoded.makeWorkoutUpsertRecord(
                                    workoutId: act.workoutId,
                                    locationName: act.locationName,
                                    sportTypeCode: sportCode,
                                    hrMaxCalibBpm: registry.hrMaxBpm,
                                    hrRestCalibBpm: registry.hrRestBpm
                                )
                                try await repository.upsertWorkoutWithTelemetry(
                                    workout: upsert,
                                    telemetry: series,
                                    gpsPolyline: gps
                                )
                                mcpWorkoutsIngested += 1
                            }
                        } catch let err as CorosMCPError {
                            if case .fitDailyQuotaExceeded = err {
                                warnings.append("FIT daily 50/day quota reached; remaining workouts deferred to tomorrow")
                                break
                            }
                            warnings.append("FIT download failed for \(act.workoutId): \(err.localizedDescription)")
                        }
                    }
                } catch {
                    warnings.append("Activities sync: \(error.localizedDescription)")
                }
            }

            if anyStreamSucceeded {
                mcpSucceeded = true
                let nowEpoch = Int64(nowProvider().timeIntervalSince1970)
                try await repository.setSyncState(key: Self.lastMcpSyncKey, text: String(nowEpoch), nowEpoch: nowEpoch)
            }
            }
        }

        // PHASE 3: On-Device Gold Recomputation & Partial-Sync Race Detection
        var touchedSet = hkTouchedBioDates.union(mcpSyncedHrvDates)
        if mcpSucceeded && (trigger == .foregroundManual || mcpStressCount > 0 || mcpHrvCount > 0 || mcpWorkoutsIngested > 0) {
            touchedSet.formUnion(mcpWindowDates)
        }
        let allTouchedBioDates = Array(touchedSet).filter { $0 > PersonalProfileStore.current.seedCutoffBioDate }.sorted()
        if !allTouchedBioDates.isEmpty {
            do {
                try await repository.recomputeGoldNights(bioDates: allTouchedBioDates)
            } catch {
                warnings.append("Gold recompute warning: \(error.localizedDescription)")
            }
        }

        var partialDates: [String] = []
        if !hkTouchedBioDates.isEmpty {
            for bd in hkTouchedBioDates.sorted() {
                if !mcpSucceeded || !mcpSyncedHrvDates.contains(bd) {
                    partialDates.append(bd)
                    try await repository.setSyncState(key: "sync_state_\(bd)", text: "partial_hk_only")
                } else {
                    try await repository.setSyncState(key: "sync_state_\(bd)", text: "complete")
                }
            }
        }

        // Detect workout cloud-race: Apple Health reported a recent COROS workout whose .FIT
        // has not landed in SQLite via COROS Cloud MCP yet.
        var workoutPendingCloud = false
        if hkWorkoutCount > 0 && mcpWorkoutsIngested == 0 {
            if let latestEnd = hkLatestWorkoutEndEpoch {
                let ageSec = nowProvider().timeIntervalSince1970 - Double(latestEnd)
                if ageSec >= -300 && ageSec <= 12 * 3600 {
                    let alreadyIngested = (try? await repository.hasWorkout(endingNearEpoch: latestEnd, toleranceSeconds: 300)) ?? false
                    if !alreadyIngested {
                        workoutPendingCloud = true
                    }
                }
            } else if !mcpSucceeded {
                workoutPendingCloud = true
            }
        }

        if !partialDates.isEmpty || workoutPendingCloud {
            let retryDelaySeconds: TimeInterval = !partialDates.isEmpty ? (15 * 60) : (10 * 60)
            try? bgScheduler.scheduleRefresh(
                identifier: Self.bgAppRefreshTaskIdentifier,
                earliestDelaySeconds: retryDelaySeconds
            )
            return SyncOutcome(
                trigger: trigger,
                status: .partialHkOnly,
                hkSleepBlocksUpserted: hkSleepCount,
                hkHeartRateUpserted: hkHRCount,
                mcpHRVUpserted: mcpHrvCount,
                mcpStressUpserted: mcpStressCount,
                mcpWorkoutsIngested: mcpWorkoutsIngested,
                partialHkOnlyBioDates: partialDates,
                warnings: warnings,
                parserNotes: parserNotes
            )
        }

        return SyncOutcome(
            trigger: trigger,
            status: .completed,
            hkSleepBlocksUpserted: hkSleepCount,
            hkHeartRateUpserted: hkHRCount,
            mcpHRVUpserted: mcpHrvCount,
            mcpStressUpserted: mcpStressCount,
            mcpWorkoutsIngested: mcpWorkoutsIngested,
            partialHkOnlyBioDates: [],
            warnings: warnings,
            parserNotes: parserNotes
        )
    }

    private func computeDirtyDateWindow(trigger: SyncTrigger) async -> (startISO: String, endISO: String) {
        let now = nowProvider()
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!

        let endISO = Self.formatISO(now, cal: cal)
        let lastEpochStr = try? await repository.getSyncStateText(key: Self.lastMcpSyncKey)
        let lastDate: Date
        if let s = lastEpochStr, let ep = TimeInterval(s) {
            lastDate = Date(timeIntervalSince1970: ep)
        } else {
            lastDate = cal.date(byAdding: .day, value: -7, to: now) ?? now
        }
        var candidateStart = cal.date(byAdding: .day, value: -2, to: lastDate) ?? lastDate
        if trigger == .foregroundManual {
            let sevenDaysAgo = cal.date(byAdding: .day, value: -7, to: now) ?? now
            candidateStart = min(candidateStart, sevenDaysAgo)
        }
        // Cap lookback to 30 days to avoid excessive chunks in a single background wake
        let maxLookback = cal.date(byAdding: .day, value: -30, to: now) ?? now
        let start = max(candidateStart, maxLookback)
        return (Self.formatISO(start, cal: cal), endISO)
    }

    private static func enumerateISODates(from startISO: String, to endISO: String) -> [String] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let sp = startISO.split(separator: "-").compactMap { Int($0) }
        let ep = endISO.split(separator: "-").compactMap { Int($0) }
        guard sp.count == 3, ep.count == 3,
              let s = cal.date(from: DateComponents(year: sp[0], month: sp[1], day: sp[2])),
              let e = cal.date(from: DateComponents(year: ep[0], month: ep[1], day: ep[2])),
              s <= e
        else {
            return []
        }
        var out: [String] = []
        var cur = s
        while cur <= e {
            out.append(formatISO(cur, cal: cal))
            guard let next = cal.date(byAdding: .day, value: 1, to: cur) else { break }
            cur = next
        }
        return out
    }

    private static func formatISO(_ date: Date, cal: Calendar) -> String {
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 1970, c.month ?? 1, c.day ?? 1)
    }
}
