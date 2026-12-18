import Foundation
#if canImport(HealthKit)
import HealthKit
#endif

// MARK: - Cross-Platform HealthKit Normalization & Overlap Resolution

public struct HealthKitDeltaBatch: Sendable, Equatable {
    public let sleepBlocks: [SleepStageBlockRecord]
    public let heartRateSamples: [IntradayHRSample]
    public let newWorkoutCount: Int
    public let latestWorkoutEndEpoch: Int64?
    public let sleepAnchorData: Data?
    public let heartRateAnchorData: Data?
    public let workoutAnchorData: Data?
    public let warnings: [String]

    public init(
        sleepBlocks: [SleepStageBlockRecord] = [],
        heartRateSamples: [IntradayHRSample] = [],
        newWorkoutCount: Int = 0,
        latestWorkoutEndEpoch: Int64? = nil,
        sleepAnchorData: Data? = nil,
        heartRateAnchorData: Data? = nil,
        workoutAnchorData: Data? = nil,
        warnings: [String] = []
    ) {
        self.sleepBlocks = sleepBlocks
        self.heartRateSamples = heartRateSamples
        self.newWorkoutCount = newWorkoutCount
        self.latestWorkoutEndEpoch = latestWorkoutEndEpoch
        self.sleepAnchorData = sleepAnchorData
        self.heartRateAnchorData = heartRateAnchorData
        self.workoutAnchorData = workoutAnchorData
        self.warnings = warnings
    }
}

public protocol HealthKitDeltaProvider: Sendable {
    func fetchAnchoredDeltas(
        sleepAnchorData: Data?,
        heartRateAnchorData: Data?,
        workoutAnchorData: Data?
    ) async throws -> HealthKitDeltaBatch

    /// Non-anchored window query used as a backfill when recent sleep nights lack 3-min overnight HR.
    func fetchRecentHeartRateSamples(days: Int) async throws -> [IntradayHRSample]
}

public extension HealthKitDeltaProvider {
    func fetchRecentHeartRateSamples(days: Int) async throws -> [IntradayHRSample] {
        []
    }
}

/// Pure, cross-platform HealthKit sleep normalization helpers (testable on macOS & iOS).
public enum HealthKitSleepNormalization: Sendable {
    /// Verified COROS App Store bundle identifier (App Store ID `1277625343`).
    public static let corosBundleIdentifier = "com.coros.coros"

    /// Deterministically trims COROS's 1-second boundary overlaps on staged sleep blocks
    /// (`deep`, `light`, `rem`, `awake`) while preserving non-staged envelopes (`in_bed`, `asleep_unspecified`).
    ///
    /// Exact rule (Section 2.5):
    /// 1. Sort staged blocks by `(startUtcEpoch, endUtcEpoch, stage.rawValue)`.
    /// 2. Advance each block's `startUtcEpoch = max(block.startUtcEpoch, prevEndUtcEpoch)`.
    /// 3. Drop any zero or negative spans (`newEnd <= newStart`).
    /// 4. Recompute `durationMin = Double(end - start) / 60.0`.
    public static func resolveStagedOverlaps(_ blocks: [SleepStageBlockRecord]) -> [SleepStageBlockRecord] {
        let staged = blocks
            .filter { $0.isStagedBlock }
            .sorted { a, b in
                if a.startUtcEpoch != b.startUtcEpoch { return a.startUtcEpoch < b.startUtcEpoch }
                if a.endUtcEpoch != b.endUtcEpoch { return a.endUtcEpoch < b.endUtcEpoch }
                return a.stage.rawValue < b.stage.rawValue
            }
        let nonStaged = blocks.filter { !$0.isStagedBlock }

        var resolved: [SleepStageBlockRecord] = []
        resolved.reserveCapacity(staged.count + nonStaged.count)

        var prevEnd: Int64 = Int64.min
        for block in staged {
            let trimmedStart = max(block.startUtcEpoch, prevEnd)
            let end = block.endUtcEpoch
            guard end > trimmedStart else {
                continue
            }
            let durationMin = Double(end - trimmedStart) / 60.0
            resolved.append(
                SleepStageBlockRecord(
                    blockId: block.blockId,
                    bioDate: block.bioDate,
                    stage: block.stage,
                    isStagedBlock: true,
                    isInMainSegment: block.isInMainSegment,
                    startUtcEpoch: trimmedStart,
                    endUtcEpoch: end,
                    tzOffsetMin: block.tzOffsetMin,
                    durationMin: durationMin,
                    sourceName: block.sourceName
                )
            )
            prevEnd = end
        }

        resolved.append(contentsOf: nonStaged)
        resolved.sort { a, b in
            if a.startUtcEpoch != b.startUtcEpoch { return a.startUtcEpoch < b.startUtcEpoch }
            if a.endUtcEpoch != b.endUtcEpoch { return a.endUtcEpoch < b.endUtcEpoch }
            return a.stage.rawValue < b.stage.rawValue
        }
        return resolved
    }

    /// Computes contract `bio_date` (`YYYY-MM-DD`) anchored to wake morning: local hour >= 16 -> date + 1 day.
    public static func computeBioDate(startUtcEpoch: Int64, tzOffsetMin: Int) -> String {
        let tz = WatchClock.timeZone(offsetMinutes: tzOffsetMin)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let dt = Date(timeIntervalSince1970: Double(startUtcEpoch))
        let comps = cal.dateComponents([.year, .month, .day, .hour], from: dt)
        if (comps.hour ?? 0) >= 16, let nextDay = cal.date(byAdding: .day, value: 1, to: dt) {
            let nc = cal.dateComponents([.year, .month, .day], from: nextDay)
            return String(format: "%04d-%02d-%02d", nc.year ?? 1970, nc.month ?? 1, nc.day ?? 1)
        }
        return String(format: "%04d-%02d-%02d", comps.year ?? 1970, comps.month ?? 1, comps.day ?? 1)
    }
}

// MARK: - Live Apple HealthKit Manager

#if canImport(HealthKit)
public enum HealthKitManagerError: Error, Sendable {
    case healthDataUnavailable
    case missingSampleTypes
}

public enum HealthKitObserverKind: String, Sendable {
    case sleepAnalysis
    case heartRate
    case workout
}

/// Strictly COROS-scoped (`HKSource.bundleIdentifier == "com.coros.coros"`) HealthKit integration.
///
/// Hard invariants:
/// - NEVER filters on `HKDevice` (COROS writes empty device metadata).
/// - NEVER persists `HKQueryAnchor` before caller commits SQLite transaction.
/// - Always calls observer completion handlers safely through the caller's `SyncCoordinator`.
public final class HealthKitManager: HealthKitDeltaProvider, @unchecked Sendable {
    private let store: HKHealthStore
    private let lock = NSLock()
    private var activeObserverQueries: [HKObserverQuery] = []

    public init(store: HKHealthStore = HKHealthStore()) {
        self.store = store
    }

    public static var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    private static var readTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = [HKObjectType.workoutType()]
        if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
            types.insert(sleep)
        }
        if let hr = HKObjectType.quantityType(forIdentifier: .heartRate) {
            types.insert(hr)
        }
        if let rhr = HKObjectType.quantityType(forIdentifier: .restingHeartRate) {
            types.insert(rhr)
        }
        return types
    }

    /// Returns `true` when iOS reports `.unnecessary` for our required read types — meaning
    /// the user has already completed the Apple Health authorization prompt and iOS has
    /// permanently stored their permission decision across app launches.
    public func hasCompletedAuthorizationRequest() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else { return false }
        do {
            let status = try await store.statusForAuthorizationRequest(toShare: [], read: Self.readTypes)
            return status == .unnecessary
        } catch {
            return false
        }
    }

    public var hasActiveObservers: Bool {
        lock.withLock { !activeObserverQueries.isEmpty }
    }

    public func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitManagerError.healthDataUnavailable
        }
        try await store.requestAuthorization(toShare: [], read: Self.readTypes)
    }

    /// Registers `HKObserverQuery` + immediate background delivery for sleep, workouts, and HR.
    /// Idempotent: stops any previously registered observer queries before executing fresh ones
    /// so repeated calls on boot or manual re-registration never leak duplicate observers.
    public func registerBackgroundObservers(
        onTrigger: @escaping @Sendable (HealthKitObserverKind, @escaping @Sendable () -> Void) -> Void
    ) async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitManagerError.healthDataUnavailable
        }
        stopObservers()
        let targets: [(HKSampleType, HealthKitObserverKind)] = [
            HKObjectType.categoryType(forIdentifier: .sleepAnalysis).map { ($0, .sleepAnalysis) },
            HKObjectType.quantityType(forIdentifier: .heartRate).map { ($0, .heartRate) },
            (HKObjectType.workoutType(), .workout),
        ].compactMap { $0 }

        for (sampleType, kind) in targets {
            #if os(iOS)
            try await store.enableBackgroundDelivery(for: sampleType, frequency: .immediate)
            #endif
            let query = HKObserverQuery(sampleType: sampleType, predicate: nil) { _, completionHandler, error in
                if error != nil {
                    completionHandler()
                    return
                }
                let boxed = SendableCompletionBox(completionHandler)
                onTrigger(kind, {
                    boxed.invoke()
                })
            }
            lock.withLock {
                activeObserverQueries.append(query)
            }
            store.execute(query)
        }
    }

    public func stopObservers() {
        let queries = lock.withLock { () -> [HKObserverQuery] in
            let copy = activeObserverQueries
            activeObserverQueries.removeAll()
            return copy
        }
        for q in queries {
            store.stop(q)
        }
    }

    // MARK: - Anchored Delta Queries (Strict `com.coros.coros` HKSource Filter)

    public func fetchAnchoredDeltas(
        sleepAnchorData: Data?,
        heartRateAnchorData: Data?,
        workoutAnchorData: Data?
    ) async throws -> HealthKitDeltaBatch {
        guard HKHealthStore.isHealthDataAvailable() else {
            return HealthKitDeltaBatch()
        }

        var warnings: [String] = []
        let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)
        let hrType = HKObjectType.quantityType(forIdentifier: .heartRate)
        let workoutType = HKObjectType.workoutType()

        var sleepBlocks: [SleepStageBlockRecord] = []
        var newSleepAnchorData = sleepAnchorData
        if let st = sleepType {
            let (sources, srcWarn) = try await resolveCorosSources(for: st)
            warnings.append(contentsOf: srcWarn)
            if !sources.isEmpty {
                let predicate = HKQuery.predicateForObjects(from: sources)
                let (samples, anchor) = try await runAnchoredQuery(
                    sampleType: st,
                    predicate: predicate,
                    anchor: unarchiveAnchor(sleepAnchorData)
                )
                newSleepAnchorData = archiveAnchor(anchor)
                let rawBlocks = samples.compactMap { sample -> SleepStageBlockRecord? in
                    guard let cat = sample as? HKCategorySample else { return nil }
                    return mapSleepCategorySample(cat)
                }
                sleepBlocks = HealthKitSleepNormalization.resolveStagedOverlaps(rawBlocks)
            }
        }

        var hrSamples: [IntradayHRSample] = []
        var newHRAnchorData = heartRateAnchorData
        if let ht = hrType {
            let (sources, srcWarn) = try await resolveCorosSources(for: ht)
            warnings.append(contentsOf: srcWarn)
            if !sources.isEmpty {
                let predicate = HKQuery.predicateForObjects(from: sources)
                let (samples, anchor) = try await runAnchoredQuery(
                    sampleType: ht,
                    predicate: predicate,
                    anchor: unarchiveAnchor(heartRateAnchorData)
                )
                newHRAnchorData = archiveAnchor(anchor)
                let bpmUnit = HKUnit.count().unitDivided(by: .minute())
                let stagedSleepSpans: [(start: Int64, end: Int64, bioDate: String)] = sleepBlocks
                    .filter(\.isStagedBlock)
                    .map { ($0.startUtcEpoch, $0.endUtcEpoch, $0.bioDate) }
                hrSamples = samples.compactMap { sample -> IntradayHRSample? in
                    guard let qty = sample as? HKQuantitySample else { return nil }
                    let bpm = qty.quantity.doubleValue(for: bpmUnit)
                    guard bpm.isFinite, bpm > 0 else { return nil }
                    let ts = Int64(qty.startDate.timeIntervalSince1970.rounded())
                    let tzMin = TimeZone.current.secondsFromGMT(for: qty.startDate) / 60
                    let matchedSleep = stagedSleepSpans.first { ts >= $0.start && ts <= $0.end }
                    let bioDate = matchedSleep?.bioDate
                        ?? HealthKitSleepNormalization.computeBioDate(startUtcEpoch: ts, tzOffsetMin: tzMin)
                    let ctx: HRContext = matchedSleep != nil ? .overnightSleep : .otherWorn
                    return IntradayHRSample(
                        tsUtcEpoch: ts,
                        hrBpm: bpm,
                        context: ctx,
                        bioDate: bioDate,
                        workoutId: nil,
                        tzOffsetMin: tzMin,
                        sourceName: qty.sourceRevision.source.name
                    )
                }
            }
        }

        var workoutCount = 0
        var latestWorkoutEndEpoch: Int64?
        var newWorkoutAnchorData = workoutAnchorData
        do {
            let (sources, srcWarn) = try await resolveCorosSources(for: workoutType)
            warnings.append(contentsOf: srcWarn)
            if !sources.isEmpty {
                let predicate = HKQuery.predicateForObjects(from: sources)
                let (samples, anchor) = try await runAnchoredQuery(
                    sampleType: workoutType,
                    predicate: predicate,
                    anchor: unarchiveAnchor(workoutAnchorData)
                )
                newWorkoutAnchorData = archiveAnchor(anchor)
                workoutCount = samples.count
                latestWorkoutEndEpoch = samples
                    .map { Int64($0.endDate.timeIntervalSince1970.rounded()) }
                    .max()
            }
        }

        return HealthKitDeltaBatch(
            sleepBlocks: sleepBlocks,
            heartRateSamples: hrSamples,
            newWorkoutCount: workoutCount,
            latestWorkoutEndEpoch: latestWorkoutEndEpoch,
            sleepAnchorData: newSleepAnchorData,
            heartRateAnchorData: newHRAnchorData,
            workoutAnchorData: newWorkoutAnchorData,
            warnings: warnings
        )
    }

    /// Backfills COROS-sourced HealthKit heart rate samples over the trailing `days` window
    /// without relying on `HKQueryAnchor` state (recovers overnight HR written after sleep blocks).
    public func fetchRecentHeartRateSamples(days: Int = 7) async throws -> [IntradayHRSample] {
        guard HKHealthStore.isHealthDataAvailable(),
              let hrType = HKObjectType.quantityType(forIdentifier: .heartRate) else {
            return []
        }
        let (sources, _) = try await resolveCorosSources(for: hrType)
        guard !sources.isEmpty else { return [] }

        let now = Date()
        let startDate = Calendar(identifier: .gregorian).date(byAdding: .day, value: -max(1, days), to: now) ?? now.addingTimeInterval(-Double(days) * 86400)
        let sourcePred = HKQuery.predicateForObjects(from: sources)
        let datePred = HKQuery.predicateForSamples(withStart: startDate, end: now, options: [])
        let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [sourcePred, datePred])

        let samples: [HKSample] = try await withCheckedThrowingContinuation { cont in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)
            let query = HKSampleQuery(
                sampleType: hrType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [sort]
            ) { _, results, error in
                if let err = error {
                    cont.resume(throwing: err)
                    return
                }
                cont.resume(returning: results ?? [])
            }
            store.execute(query)
        }

        let bpmUnit = HKUnit.count().unitDivided(by: .minute())
        return samples.compactMap { sample -> IntradayHRSample? in
            guard let qty = sample as? HKQuantitySample else { return nil }
            let bpm = qty.quantity.doubleValue(for: bpmUnit)
            guard bpm.isFinite, bpm > 0 else { return nil }
            let ts = Int64(qty.startDate.timeIntervalSince1970.rounded())
            let tzMin = TimeZone.current.secondsFromGMT(for: qty.startDate) / 60
            let bioDate = HealthKitSleepNormalization.computeBioDate(startUtcEpoch: ts, tzOffsetMin: tzMin)
            return IntradayHRSample(
                tsUtcEpoch: ts,
                hrBpm: bpm,
                context: .otherWorn,
                bioDate: bioDate,
                workoutId: nil,
                tzOffsetMin: tzMin,
                sourceName: qty.sourceRevision.source.name
            )
        }
    }

    private func resolveCorosSources(for sampleType: HKSampleType) async throws -> (Set<HKSource>, [String]) {
        try await withCheckedThrowingContinuation { cont in
            let query = HKSourceQuery(sampleType: sampleType, samplePredicate: nil) { _, sources, error in
                if let err = error {
                    cont.resume(throwing: err)
                    return
                }
                var matched: Set<HKSource> = []
                var warnings: [String] = []
                for src in sources ?? [] {
                    if src.bundleIdentifier == HealthKitSleepNormalization.corosBundleIdentifier {
                        matched.insert(src)
                    } else if src.name.caseInsensitiveCompare("COROS") == .orderedSame {
                        warnings.append(
                            "Diagnostic: Found HKSource named 'COROS' with unexpected bundleIdentifier '\(src.bundleIdentifier)' (ignored)"
                        )
                    }
                }
                cont.resume(returning: (matched, warnings))
            }
            store.execute(query)
        }
    }

    private func runAnchoredQuery(
        sampleType: HKSampleType,
        predicate: NSPredicate,
        anchor: HKQueryAnchor?
    ) async throws -> ([HKSample], HKQueryAnchor?) {
        try await withCheckedThrowingContinuation { cont in
            let query = HKAnchoredObjectQuery(
                type: sampleType,
                predicate: predicate,
                anchor: anchor,
                limit: HKObjectQueryNoLimit
            ) { _, added, _, newAnchor, error in
                if let err = error {
                    cont.resume(throwing: err)
                    return
                }
                cont.resume(returning: (added ?? [], newAnchor))
            }
            store.execute(query)
        }
    }

    private func mapSleepCategorySample(_ sample: HKCategorySample) -> SleepStageBlockRecord? {
        guard let val = HKCategoryValueSleepAnalysis(rawValue: sample.value) else { return nil }
        let stage: SleepStage
        switch val {
        case .asleepCore: stage = .light
        case .asleepDeep: stage = .deep
        case .asleepREM: stage = .rem
        case .awake: stage = .awake
        case .asleepUnspecified: stage = .asleepUnspecified
        case .inBed: stage = .inBed
        @unknown default: return nil
        }

        let startEpoch = Int64(sample.startDate.timeIntervalSince1970.rounded())
        let endEpoch = Int64(sample.endDate.timeIntervalSince1970.rounded())
        guard endEpoch > startEpoch else { return nil }

        let tzMin = TimeZone.current.secondsFromGMT(for: sample.startDate) / 60
        let bioDate = HealthKitSleepNormalization.computeBioDate(startUtcEpoch: startEpoch, tzOffsetMin: tzMin)
        let blockId = "\(bioDate)_\(startEpoch)_\(stage.rawValue)"

        return SleepStageBlockRecord(
            blockId: blockId,
            bioDate: bioDate,
            stage: stage,
            isStagedBlock: stage.isStaged,
            isInMainSegment: stage.isStaged,
            startUtcEpoch: startEpoch,
            endUtcEpoch: endEpoch,
            tzOffsetMin: tzMin,
            durationMin: Double(endEpoch - startEpoch) / 60.0,
            sourceName: sample.sourceRevision.source.name
        )
    }

    private func unarchiveAnchor(_ data: Data?) -> HKQueryAnchor? {
        guard let data else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: data)
    }

    private func archiveAnchor(_ anchor: HKQueryAnchor?) -> Data? {
        guard let anchor else { return nil }
        return try? NSKeyedArchiver.archivedData(withRootObject: anchor, requiringSecureCoding: true)
    }
}

private struct SendableCompletionBox: @unchecked Sendable {
    private let handler: HKObserverQueryCompletionHandler
    init(_ handler: @escaping HKObserverQueryCompletionHandler) {
        self.handler = handler
    }
    func invoke() {
        handler()
    }
}
#endif
