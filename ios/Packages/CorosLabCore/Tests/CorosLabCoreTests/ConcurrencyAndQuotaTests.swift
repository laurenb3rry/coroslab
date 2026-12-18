import CorosLabCore
import Foundation
import GRDB
import XCTest

// MARK: - Test Doubles

private final class CountingMockHTTPTransport: HTTPTransport, @unchecked Sendable {
    private let lock = NSLock()
    private var _requestCount = 0
    private var _requests: [URLRequest] = []
    private let handler: @Sendable (URLRequest, Int) async throws -> HTTPResponse

    var requestCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return _requestCount
    }

    var recordedRequests: [URLRequest] {
        lock.lock()
        defer { lock.unlock() }
        return _requests
    }

    init(handler: @escaping @Sendable (URLRequest, Int) async throws -> HTTPResponse) {
        self.handler = handler
    }

    func send(_ request: URLRequest) async throws -> HTTPResponse {
        let idx: Int = lock.withLock {
            _requestCount += 1
            _requests.append(request)
            return _requestCount
        }
        return try await handler(request, idx)
    }
}

private struct MockProtectedDataProvider: ProtectedDataAvailabilityProvider {
    let available: Bool
    func isProtectedDataAvailable() async -> Bool { available }
}

private final class MockBackgroundRefreshScheduler: BackgroundRefreshScheduler, @unchecked Sendable {
    private let lock = NSLock()
    private var _scheduled: [(String, TimeInterval)] = []

    var scheduled: [(String, TimeInterval)] {
        lock.lock()
        defer { lock.unlock() }
        return _scheduled
    }

    func scheduleRefresh(identifier: String, earliestDelaySeconds: TimeInterval) throws {
        lock.lock()
        defer { lock.unlock() }
        _scheduled.append((identifier, earliestDelaySeconds))
    }
}

private final class InMemoryPendingStore: PendingSyncFlagStore, @unchecked Sendable {
    private let lock = NSLock()
    private var triggers: [SyncTrigger] = []

    func recordPendingTrigger(_ trigger: SyncTrigger) {
        lock.lock()
        defer { lock.unlock() }
        triggers.append(trigger)
    }

    func drainPendingTriggers() -> [SyncTrigger] {
        lock.lock()
        defer { lock.unlock() }
        let out = triggers
        triggers.removeAll()
        return out
    }

    func hasPendingTriggers() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return !triggers.isEmpty
    }
}

private struct MockHealthKitProvider: HealthKitDeltaProvider {
    let batch: HealthKitDeltaBatch
    func fetchAnchoredDeltas(
        sleepAnchorData: Data?,
        heartRateAnchorData: Data?,
        workoutAnchorData: Data?
    ) async throws -> HealthKitDeltaBatch {
        batch
    }
}

// MARK: - Tests

final class ConcurrencyAndQuotaTests: XCTestCase {

    /// (a) 20 concurrent `validAccessToken()` calls on an expiring token MUST fire EXACTLY 1
    /// refresh HTTP call and atomically rotate refresh token `R1 -> R2`.
    func testSingleFlightConcurrentTokenRefreshRotatesOnce() async throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let expiringTokens = OAuthTokens(
            clientId: "client-123",
            mcpResourceURL: "https://mcpus.coros.com/mcp",
            authorizationEndpoint: "https://mcpus.coros.com/oauth2/authorize",
            tokenEndpoint: "https://mcpus.coros.com/oauth2/token",
            redirectURI: "https://coroslab.workers.dev/oauth/callback",
            accessToken: "access-old",
            refreshToken: "R1",
            expiresAtEpoch: now.timeIntervalSince1970 + 60 // inside 300s proactive refresh leeway
        )
        let store = InMemoryTokenStore(initial: expiringTokens)

        let transport = CountingMockHTTPTransport { req, _ in
            // Simulate realistic network latency so all 20 tasks contend simultaneously
            try await Task.sleep(nanoseconds: 50_000_000)
            let bodyStr = String(data: req.httpBody ?? Data(), encoding: .utf8) ?? ""
            XCTAssertTrue(bodyStr.contains("refresh_token=R1"))
            let respJSON = """
            {"access_token":"access-new-2","refresh_token":"R2","expires_in":3600,"token_type":"Bearer"}
            """
            return HTTPResponse(statusCode: 200, body: Data(respJSON.utf8))
        }

        let manager = OAuthTokenManager(
            redirectMode: .cloudflareShim(redirectURL: URL(string: "https://coroslab.workers.dev/oauth/callback")!),
            tokenStore: store,
            transport: transport,
            nowProvider: { now }
        )

        let results: [String] = try await withThrowingTaskGroup(of: String.self) { group in
            for _ in 0..<20 {
                group.addTask {
                    try await manager.validAccessToken()
                }
            }
            var out: [String] = []
            for try await token in group {
                out.append(token)
            }
            return out
        }

        XCTAssertEqual(results.count, 20)
        XCTAssertTrue(results.allSatisfy { $0 == "access-new-2" })
        XCTAssertEqual(transport.requestCount, 1, "20 concurrent callers MUST share exactly 1 refresh request!")
        let persisted = try store.loadTokens()
        XCTAssertEqual(persisted?.refreshToken, "R2")
        XCTAssertEqual(persisted?.accessToken, "access-new-2")
        let state = await manager.authState
        XCTAssertEqual(state, .authenticated)
    }

    func testInvalidGrantTransitionsToReauthRequired() async throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let expired = OAuthTokens(
            clientId: "client-123",
            mcpResourceURL: "https://mcpus.coros.com/mcp",
            authorizationEndpoint: "https://mcpus.coros.com/oauth2/authorize",
            tokenEndpoint: "https://mcpus.coros.com/oauth2/token",
            redirectURI: "https://coroslab.workers.dev/oauth/callback",
            accessToken: "access-expired",
            refreshToken: "R-revoked",
            expiresAtEpoch: now.timeIntervalSince1970 - 10
        )
        let store = InMemoryTokenStore(initial: expired)
        let transport = CountingMockHTTPTransport { _, _ in
            HTTPResponse(statusCode: 400, body: Data(#"{"error":"invalid_grant","error_description":"Refresh token revoked"}"#.utf8))
        }

        let manager = OAuthTokenManager(
            redirectMode: .universalLink(host: "coroslab.example.com", path: "/oauth/callback"),
            tokenStore: store,
            transport: transport,
            nowProvider: { now }
        )

        do {
            _ = try await manager.validAccessToken()
            XCTFail("Expected reauthRequired error")
        } catch let err as OAuthError {
            guard case .reauthRequired = err else {
                XCTFail("Expected .reauthRequired, got \(err)")
                return
            }
        }
        let state = await manager.authState
        guard case .reauthRequired = state else {
            XCTFail("Expected authState == .reauthRequired, got \(state)")
            return
        }
    }

    /// (b) Local 50/day `.FIT` quota ledger throws on 51st call AND skips already-persisted `workout_id`s
    /// with zero network calls and zero quota consumed. Also verifies SSE `text/event-stream` & `Mcp-Session-Id`.
    func testFitQuota50PerDayAndSkipExistingWorkouts() async throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("coroslab-quota-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let dbPath = tmpDir.appendingPathComponent("test.sqlite").path
        let dbManager = try DatabaseManager(path: dbPath)
        try await dbManager.write { db in
            try db.execute(sql: """
            CREATE TABLE sync_state (
              key TEXT PRIMARY KEY NOT NULL,
              value_text TEXT,
              value_blob BLOB,
              updated_at_epoch INTEGER NOT NULL
            );
            CREATE TABLE workouts (
              workout_id TEXT PRIMARY KEY NOT NULL,
              sport TEXT
            );
            CREATE TABLE sleep_stage_blocks (
              block_id TEXT PRIMARY KEY NOT NULL,
              bio_date TEXT,
              stage TEXT,
              is_staged_block INTEGER,
              is_in_main_segment INTEGER,
              start_utc INTEGER,
              end_utc INTEGER,
              tz_offset_min INTEGER,
              duration_min REAL,
              source_name TEXT,
              UNIQUE(start_utc, end_utc, stage)
            );
            INSERT INTO workouts (workout_id, sport) VALUES ('existing_workout_999', 'running');
            """)
        }

        let repo = CorosRepository(databaseManager: dbManager)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let validTokens = OAuthTokens(
            clientId: "c1",
            mcpResourceURL: "https://mcpus.coros.com/mcp",
            authorizationEndpoint: "https://mcpus.coros.com/oauth2/authorize",
            tokenEndpoint: "https://mcpus.coros.com/oauth2/token",
            redirectURI: "https://coroslab.workers.dev/oauth/callback",
            accessToken: "valid-token",
            refreshToken: "R1",
            expiresAtEpoch: now.timeIntervalSince1970 + 7200
        )
        let tokenMgr = OAuthTokenManager(
            redirectMode: .cloudflareShim(redirectURL: URL(string: "https://coroslab.workers.dev/oauth/callback")!),
            tokenStore: InMemoryTokenStore(initial: validTokens),
            nowProvider: { now }
        )

        let fakeFitB64 = Data("FAKE_FIT_BYTES".utf8).base64EncodedString()
        let transport = CountingMockHTTPTransport { req, idx in
            if idx == 1 {
                // Initialize returns Mcp-Session-Id via JSON
                return HTTPResponse(
                    statusCode: 200,
                    headers: ["Content-Type": "application/json", "Mcp-Session-Id": "sess-xyz-789"],
                    body: Data(#"{"jsonrpc":"2.0","id":1,"result":{"protocolVersion":"2025-03-26"}}"#.utf8)
                )
            }
            // Verify Mcp-Session-Id forwarded on tool calls & return SSE event-stream!
            XCTAssertEqual(req.value(forHTTPHeaderField: "Mcp-Session-Id"), "sess-xyz-789")
            let sse = "event: message\ndata: {\"jsonrpc\":\"2.0\",\"id\":\(idx),\"result\":{\"content\":[{\"type\":\"resource\",\"resource\":{\"blob\":\"\(fakeFitB64)\"}}]}}\n\n"
            return HTTPResponse(
                statusCode: 200,
                headers: ["Content-Type": "text/event-stream"],
                body: Data(sse.utf8)
            )
        }

        let client = CorosMCPClient(
            tokenManager: tokenMgr,
            repository: repo,
            transport: transport,
            baseBackoffNanoseconds: 1_000_000,
            todayISOProvider: { "2026-12-17" }
        )

        // 1. Existing workout must be skipped with ZERO network calls & ZERO quota used
        let skipped = try await client.downloadFitFileIfNeeded(labelId: "existing_workout_999", sportType: 100)
        XCTAssertNil(skipped)
        XCTAssertEqual(transport.requestCount, 0)
        let remBefore = try await repo.remainingFitQuota(todayISO: "2026-12-17")
        XCTAssertEqual(remBefore, 50)

        // 2. Download 50 distinct new workouts -> all succeed
        for i in 1...50 {
            let dl = try await client.downloadFitFileIfNeeded(labelId: "new_workout_\(i)", sportType: 100)
            XCTAssertEqual(dl?.fitBytes, Data("FAKE_FIT_BYTES".utf8))
        }
        let remAfter50 = try await repo.remainingFitQuota(todayISO: "2026-12-17")
        XCTAssertEqual(remAfter50, 0)

        // 3. 51st call MUST throw fitDailyQuotaExceeded without hitting network
        let callsBefore51 = transport.requestCount
        do {
            _ = try await client.downloadFitFileIfNeeded(labelId: "new_workout_51", sportType: 100)
            XCTFail("Expected fitDailyQuotaExceeded on 51st call")
        } catch let err as CorosMCPError {
            XCTAssertEqual(err, .fitDailyQuotaExceeded(date: "2026-12-17", limit: 50))
        }
        XCTAssertEqual(transport.requestCount, callsBefore51)
    }

    /// (c) `resolveStagedOverlaps` trims 1-second COROS stage boundary overlaps deterministically
    /// and preserves non-staged `in_bed` envelopes untouched.
    func testResolveStagedOverlapsTrimsOneSecondCorosOverlaps() {
        let blocks: [SleepStageBlockRecord] = [
            // Outer in_bed envelope (must NOT be trimmed or block staged blocks)
            SleepStageBlockRecord(
                blockId: "b_inbed", bioDate: "2026-12-10", stage: .inBed,
                isStagedBlock: false, isInMainSegment: true,
                startUtcEpoch: 1000, endUtcEpoch: 2000, tzOffsetMin: -480, durationMin: 1000.0 / 60.0
            ),
            // First staged block: 1000..1302 (ends at :02)
            SleepStageBlockRecord(
                blockId: "b1", bioDate: "2026-12-10", stage: .light,
                isStagedBlock: true, isInMainSegment: true,
                startUtcEpoch: 1000, endUtcEpoch: 1302, tzOffsetMin: -480, durationMin: 302.0 / 60.0
            ),
            // Second staged block: 1301..1600 (1-second overlap at :01!)
            SleepStageBlockRecord(
                blockId: "b2", bioDate: "2026-12-10", stage: .deep,
                isStagedBlock: true, isInMainSegment: true,
                startUtcEpoch: 1301, endUtcEpoch: 1600, tzOffsetMin: -480, durationMin: 299.0 / 60.0
            ),
            // Completely engulfed duplicate staged block (must be dropped)
            SleepStageBlockRecord(
                blockId: "b_dup", bioDate: "2026-12-10", stage: .rem,
                isStagedBlock: true, isInMainSegment: true,
                startUtcEpoch: 1400, endUtcEpoch: 1550, tzOffsetMin: -480, durationMin: 150.0 / 60.0
            ),
        ]

        let resolved = HealthKitSleepNormalization.resolveStagedOverlaps(blocks)
        let staged = resolved.filter(\.isStagedBlock)
        let envelopes = resolved.filter { !$0.isStagedBlock }

        XCTAssertEqual(envelopes.count, 1)
        XCTAssertEqual(envelopes[0].startUtcEpoch, 1000)
        XCTAssertEqual(envelopes[0].endUtcEpoch, 2000)

        XCTAssertEqual(staged.count, 2)
        XCTAssertEqual(staged[0].startUtcEpoch, 1000)
        XCTAssertEqual(staged[0].endUtcEpoch, 1302)
        XCTAssertEqual(staged[1].startUtcEpoch, 1302, "1-second overlap must be trimmed to prevEnd (1302)")
        XCTAssertEqual(staged[1].endUtcEpoch, 1600)
        XCTAssertEqual(staged[1].durationMin, 298.0 / 60.0, accuracy: 1e-9)
    }

    func testSyncCoordinatorLockedDeferralAndPartialHkOnlyScheduling() async throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("coroslab-sync-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let dbManager = try DatabaseManager(path: tmpDir.appendingPathComponent("sync.sqlite").path)
        try await dbManager.write { db in
            try db.execute(sql: """
            CREATE TABLE sync_state (
              key TEXT PRIMARY KEY NOT NULL,
              value_text TEXT,
              value_blob BLOB,
              updated_at_epoch INTEGER NOT NULL
            );
            CREATE TABLE sleep_stage_blocks (
              block_id TEXT PRIMARY KEY NOT NULL,
              bio_date TEXT,
              stage TEXT,
              is_staged_block INTEGER,
              is_in_main_segment INTEGER,
              start_utc INTEGER,
              end_utc INTEGER,
              tz_offset_min INTEGER,
              duration_min REAL,
              source_name TEXT,
              UNIQUE(start_utc, end_utc, stage)
            );
            """)
        }
        let repo = CorosRepository(databaseManager: dbManager)
        let pending = InMemoryPendingStore()
        let scheduler = MockBackgroundRefreshScheduler()

        // 1. Locked device must defer & still call completion handler via defer!
        let lockedCoord = SyncCoordinator(
            repository: repo,
            protectedDataProvider: MockProtectedDataProvider(available: false),
            bgScheduler: scheduler,
            pendingStore: pending
        )
        let completionCalled = LockFlag()
        let lockedOutcome = await lockedCoord.handleObserverWake(trigger: .sleepObserver) {
            completionCalled.set()
        }
        XCTAssertTrue(completionCalled.value, "HKObserverQuery completion MUST always be called via defer")
        XCTAssertEqual(lockedOutcome.status, .deferredLocked)
        XCTAssertTrue(pending.hasPendingTriggers())

        // 2. Unlocked device with HK sleep blocks but no MCP HRV yet -> partial_hk_only + 15m BGAppRefreshTask!
        let hkBatch = HealthKitDeltaBatch(
            sleepBlocks: [
                SleepStageBlockRecord(
                    blockId: "2026-12-17_1_deep", bioDate: "2026-12-17", stage: .deep,
                    isStagedBlock: true, isInMainSegment: true,
                    startUtcEpoch: 1_797_500_000, endUtcEpoch: 1_797_501_800,
                    tzOffsetMin: -480, durationMin: 30.0
                ),
            ],
            sleepAnchorData: Data("anchor-v1".utf8)
        )
        let unlockedCoord = SyncCoordinator(
            repository: repo,
            healthKitProvider: MockHealthKitProvider(batch: hkBatch),
            mcpClient: nil,
            protectedDataProvider: MockProtectedDataProvider(available: true),
            bgScheduler: scheduler,
            pendingStore: pending
        )
        let partialOutcome = try await unlockedCoord.handleProtectedDataDidBecomeAvailable()
        XCTAssertEqual(partialOutcome?.status, .partialHkOnly)
        XCTAssertEqual(partialOutcome?.partialHkOnlyBioDates, ["2026-12-17"])
        XCTAssertEqual(scheduler.scheduled.count, 1)
        XCTAssertEqual(scheduler.scheduled[0].1, 15 * 60, accuracy: 0.1)
        let savedAnchor = try await repo.getSyncStateBlob(key: SyncCoordinator.sleepAnchorKey)
        XCTAssertEqual(savedAnchor, Data("anchor-v1".utf8))
    }

    func testWorkoutCloudRaceSchedulesOneShotTenMinuteRetryOnlyWhenMissingInSQLite() async throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("coroslab-workout-race-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let dbManager = try DatabaseManager(path: tmpDir.appendingPathComponent("race.sqlite").path)
        try await dbManager.write { db in
            try db.execute(sql: """
            CREATE TABLE sync_state (
              key TEXT PRIMARY KEY NOT NULL,
              value_text TEXT,
              value_blob BLOB,
              updated_at_epoch INTEGER NOT NULL
            );
            CREATE TABLE workouts (
              workout_id TEXT PRIMARY KEY NOT NULL,
              start_utc INTEGER,
              end_utc INTEGER
            );
            """)
        }
        let repo = CorosRepository(databaseManager: dbManager)
        let scheduler = MockBackgroundRefreshScheduler()
        let workoutEndEpoch: Int64 = 1_797_600_000
        let fixedNow = Date(timeIntervalSince1970: Double(workoutEndEpoch + 120)) // 2 min after workout ended

        let hkWorkoutBatch = HealthKitDeltaBatch(
            newWorkoutCount: 1,
            latestWorkoutEndEpoch: workoutEndEpoch
        )
        let coord = SyncCoordinator(
            repository: repo,
            healthKitProvider: MockHealthKitProvider(batch: hkWorkoutBatch),
            mcpClient: nil,
            bgScheduler: scheduler,
            nowProvider: { fixedNow }
        )

        // 1. Recent HK workout not yet in SQLite -> schedules one-shot +10 min BGAppRefreshTask retry!
        let raceOutcome = try await coord.runCoalescedSync(trigger: .workoutObserver)
        XCTAssertEqual(raceOutcome.status, .partialHkOnly)
        XCTAssertEqual(scheduler.scheduled.count, 1)
        XCTAssertEqual(scheduler.scheduled[0].1, 10 * 60, accuracy: 0.1)

        // 2. Once the workout exists in SQLite (matching end_utc within 5 min) -> NO retry scheduled!
        try await dbManager.write { db in
            try db.execute(
                sql: "INSERT INTO workouts (workout_id, start_utc, end_utc) VALUES ('w_today', ?, ?)",
                arguments: [workoutEndEpoch - 3600, workoutEndEpoch - 5]
            )
        }
        let cleanOutcome = try await coord.runCoalescedSync(trigger: .workoutObserver)
        XCTAssertEqual(cleanOutcome.status, .completed)
        XCTAssertEqual(scheduler.scheduled.count, 1, "Already-ingested workout must NOT schedule another background retry")
    }

    /// (d) `Double.finiteOrNil` sanitizes `NaN` and `±Inf`.
    func testDoubleFiniteOrNilSanitization() {
        XCTAssertNil(Double.nan.finiteOrNil)
        XCTAssertNil(Double.signalingNaN.finiteOrNil)
        XCTAssertNil(Double.infinity.finiteOrNil)
        XCTAssertNil((-Double.infinity).finiteOrNil)
        XCTAssertEqual((48.75).finiteOrNil, 48.75)

        let optNaN: Double? = Double.nan
        let optInf: Double? = Double.infinity
        let optNil: Double? = nil
        let optVal: Double? = -1.25
        XCTAssertNil(optNaN.finiteOrNil)
        XCTAssertNil(optInf.finiteOrNil)
        XCTAssertNil(optNil.finiteOrNil)
        XCTAssertEqual(optVal.finiteOrNil, -1.25)
    }
}

private final class LockFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var flag = false
    var value: Bool {
        lock.lock()
        defer { lock.unlock() }
        return flag
    }
    func set() {
        lock.lock()
        defer { lock.unlock() }
        flag = true
    }
}
