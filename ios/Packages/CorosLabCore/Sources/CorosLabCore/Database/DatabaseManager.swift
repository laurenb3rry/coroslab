import Compression
import Foundation
import GRDB

public enum DatabaseManagerError: Error, Sendable {
    case invalidGzipArchive(String)
    case gzipChecksumMismatch(expected: UInt32, actual: UInt32)
    case gzipSizeMismatch(expected: UInt32, actual: UInt32)
    case integrityCheckFailed(String)
    case seedVerificationFailed(String)
}

/// Manages atomic first-launch unpacking of `coros_seed.sqlite.gz` and thread-safe GRDB `DatabasePool` access.
public final class DatabaseManager: Sendable {
    public let databaseURL: URL
    public let dbPool: DatabasePool

    /// Opens an existing SQLite database file directly in WAL mode (ideal for unit tests and inspection).
    public init(path: String, readOnly: Bool = false) throws {
        self.databaseURL = URL(fileURLWithPath: path)
        var config = Configuration()
        config.readonly = readOnly
        config.foreignKeysEnabled = false
        config.prepareDatabase { db in
            if !readOnly {
                try db.execute(sql: "PRAGMA journal_mode = WAL")
                try db.execute(sql: "PRAGMA synchronous = NORMAL")
                try db.execute(sql: "PRAGMA temp_store = MEMORY")
            }
        }
        self.dbPool = try DatabasePool(path: path, configuration: config)
        if !readOnly {
            try self.dbPool.write { db in
                try Self.ensureV10Tables(in: db)
            }
        }
    }

    /// Idempotent v10 schema migration creating `body_reviews` and `expert_online_state`
    /// without disturbing any existing Silver or Gold tables.
    public static func ensureV10Tables(in db: Database) throws {
        try db.execute(sql: """
        CREATE TABLE IF NOT EXISTS body_reviews (
          workout_id            TEXT PRIMARY KEY NOT NULL,
          sport_type            TEXT NOT NULL,
          completed_at          INTEGER NOT NULL,
          front_regions_json    TEXT NOT NULL DEFAULT '[]',
          back_regions_json     TEXT NOT NULL DEFAULT '[]',
          doctor_diagnosis_json TEXT,
          review_version        INTEGER NOT NULL DEFAULT 1,
          updated_at            INTEGER NOT NULL
        );
        """)
        try db.execute(sql: """
        CREATE INDEX IF NOT EXISTS idx_body_reviews_completed
          ON body_reviews(completed_at DESC);
        """)
        try db.execute(sql: """
        CREATE TABLE IF NOT EXISTS expert_online_state (
          expert_id             TEXT PRIMARY KEY NOT NULL,
          state_json            TEXT NOT NULL,
          sample_count          INTEGER NOT NULL DEFAULT 0,
          last_target_date      TEXT,
          updated_at            INTEGER NOT NULL
        );
        """)
    }

    /// Atomically unpacks `coros_seed.sqlite.gz` to `destinationURL` on first launch, verifies
    /// `PRAGMA integrity_check == "ok"` and minimum row counts, swaps atomically via `replaceItemAt`,
    /// sets `isExcludedFromBackup = true`, and opens GRDB in WAL mode.
    ///
    /// If a valid database already exists at `destinationURL`, it is opened directly without overwriting user sync data.
    public static func openOrUnpackSeed(
        seedGzipURL: URL,
        destinationURL: URL,
        minimumWorkouts: Int = 1,
        minimumNightFeatures: Int = 1
    ) throws -> DatabaseManager {
        let fm = FileManager.default
        let parentDir = destinationURL.deletingLastPathComponent()
        try fm.createDirectory(at: parentDir, withIntermediateDirectories: true)

        if !fm.fileExists(atPath: destinationURL.path) {
            try atomicUnpackSeed(
                seedGzipURL: seedGzipURL,
                destinationURL: destinationURL,
                minimumWorkouts: minimumWorkouts,
                minimumNightFeatures: minimumNightFeatures
            )
        } else {
            // Ensure backup exclusion is preserved on existing DB
            var urlToMark = destinationURL
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? urlToMark.setResourceValues(values)
        }

        return try DatabaseManager(path: destinationURL.path)
    }

    /// Atomically unpacks and validates a `.sqlite.gz` archive to `destinationURL`.
    public static func atomicUnpackSeed(
        seedGzipURL: URL,
        destinationURL: URL,
        minimumWorkouts: Int = 1,
        minimumNightFeatures: Int = 1
    ) throws {
        let fm = FileManager.default
        let parentDir = destinationURL.deletingLastPathComponent()
        try fm.createDirectory(at: parentDir, withIntermediateDirectories: true)

        let tmpURL = parentDir.appendingPathComponent(".\(destinationURL.lastPathComponent).\(UUID().uuidString).tmp")
        defer {
            if fm.fileExists(atPath: tmpURL.path) {
                try? fm.removeItem(at: tmpURL)
            }
            for suffix in ["-wal", "-shm"] {
                let sidecar = URL(fileURLWithPath: tmpURL.path + suffix)
                if fm.fileExists(atPath: sidecar.path) {
                    try? fm.removeItem(at: sidecar)
                }
            }
        }

        try decompressGzipFile(from: seedGzipURL, to: tmpURL)

        // Verify SQLite integrity and minimum seed row counts using a short-lived DatabaseQueue
        do {
            let queue = try DatabaseQueue(path: tmpURL.path)
            try queue.read { db in
                let integrity = try String.fetchOne(db, sql: "PRAGMA integrity_check") ?? "unknown"
                guard integrity.lowercased() == "ok" else {
                    throw DatabaseManagerError.integrityCheckFailed(integrity)
                }
                let workoutCount = try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM workouts") ?? 0
                guard workoutCount >= minimumWorkouts else {
                    throw DatabaseManagerError.seedVerificationFailed(
                        "Expected >= \(minimumWorkouts) workouts, found \(workoutCount)"
                    )
                }
                let nightCount = try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM gold_night_features") ?? 0
                guard nightCount >= minimumNightFeatures else {
                    throw DatabaseManagerError.seedVerificationFailed(
                        "Expected >= \(minimumNightFeatures) gold_night_features, found \(nightCount)"
                    )
                }
            }
        }

        // Atomic swap into destinationURL
        if fm.fileExists(atPath: destinationURL.path) {
            _ = try fm.replaceItemAt(destinationURL, withItemAt: tmpURL, backupItemName: nil, options: [])
        } else {
            try fm.moveItem(at: tmpURL, to: destinationURL)
        }

        // Exclude SQLite database from iCloud backup
        var finalURL = destinationURL
        var resourceValues = URLResourceValues()
        resourceValues.isExcludedFromBackup = true
        try finalURL.setResourceValues(resourceValues)
    }

    // MARK: - Async Thread-Safe GRDB Helpers

    /// Executes an asynchronous read off the calling actor. Never call synchronously on `@MainActor`.
    public func read<T: Sendable>(_ block: @Sendable @escaping (Database) throws -> T) async throws -> T {
        try await dbPool.read(block)
    }

    /// Executes an asynchronous write transaction off the calling actor.
    public func write<T: Sendable>(_ block: @Sendable @escaping (Database) throws -> T) async throws -> T {
        try await dbPool.write(block)
    }

    // MARK: - RFC 1952 Gzip Decompressor (Zero C-Zlib Dependencies)

    /// Streams an RFC 1952 `.gz` file to `outputURL`, verifying header flags, CRC-32, and ISIZE.
    public static func decompressGzipFile(from gzipURL: URL, to outputURL: URL) throws {
        let compressed = try Data(contentsOf: gzipURL, options: .mappedIfSafe)
        guard compressed.count >= 18 else {
            throw DatabaseManagerError.invalidGzipArchive("Archive too short (\(compressed.count) bytes)")
        }

        // Parse RFC 1952 header
        guard compressed[0] == 0x1F, compressed[1] == 0x8B else {
            throw DatabaseManagerError.invalidGzipArchive("Invalid gzip magic bytes")
        }
        guard compressed[2] == 0x08 else {
            throw DatabaseManagerError.invalidGzipArchive("Unsupported compression method \(compressed[2])")
        }
        let flags = compressed[3]
        var offset = 10

        // FEXTRA
        if (flags & 0x04) != 0 {
            guard offset + 2 <= compressed.count - 8 else {
                throw DatabaseManagerError.invalidGzipArchive("Truncated FEXTRA header")
            }
            let xlen = Int(compressed[offset]) | (Int(compressed[offset + 1]) << 8)
            offset += 2 + xlen
        }
        // FNAME (zero-terminated)
        if (flags & 0x08) != 0 {
            while offset < compressed.count - 8 && compressed[offset] != 0 {
                offset += 1
            }
            offset += 1
        }
        // FCOMMENT (zero-terminated)
        if (flags & 0x10) != 0 {
            while offset < compressed.count - 8 && compressed[offset] != 0 {
                offset += 1
            }
            offset += 1
        }
        // FHCRC
        if (flags & 0x02) != 0 {
            offset += 2
        }

        let trailerOffset = compressed.count - 8
        guard offset < trailerOffset else {
            throw DatabaseManagerError.invalidGzipArchive("Truncated gzip payload")
        }

        let expectedCRC32: UInt32 =
            UInt32(compressed[trailerOffset])
            | (UInt32(compressed[trailerOffset + 1]) << 8)
            | (UInt32(compressed[trailerOffset + 2]) << 16)
            | (UInt32(compressed[trailerOffset + 3]) << 24)
        let expectedISize: UInt32 =
            UInt32(compressed[trailerOffset + 4])
            | (UInt32(compressed[trailerOffset + 5]) << 8)
            | (UInt32(compressed[trailerOffset + 6]) << 16)
            | (UInt32(compressed[trailerOffset + 7]) << 24)

        // Create output file and stream-decompress raw RFC 1951 deflate payload
        FileManager.default.createFile(atPath: outputURL.path, contents: nil)
        let handle = try FileHandle(forWritingTo: outputURL)
        defer { try? handle.close() }

        let dummySrc = UnsafePointer<UInt8>(bitPattern: 1)!
        let dummyDst = UnsafeMutablePointer<UInt8>(bitPattern: 1)!
        var stream = compression_stream(
            dst_ptr: dummyDst,
            dst_size: 0,
            src_ptr: dummySrc,
            src_size: 0,
            state: nil
        )
        guard compression_stream_init(&stream, COMPRESSION_STREAM_DECODE, COMPRESSION_ZLIB) == COMPRESSION_STATUS_OK else {
            throw DatabaseManagerError.invalidGzipArchive("compression_stream_init failed")
        }
        defer { compression_stream_destroy(&stream) }

        let chunkSize = 131_072
        let outBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: chunkSize)
        defer { outBuffer.deallocate() }

        var crc: UInt32 = 0xFFFF_FFFF
        var totalOutBytes: UInt64 = 0

        try compressed.withUnsafeBytes { rawBuf in
            guard let basePtr = rawBuf.baseAddress?.assumingMemoryBound(to: UInt8.self) else {
                throw DatabaseManagerError.invalidGzipArchive("Empty buffer")
            }
            stream.src_ptr = basePtr.advanced(by: offset)
            stream.src_size = trailerOffset - offset

            while true {
                stream.dst_ptr = outBuffer
                stream.dst_size = chunkSize
                let status = compression_stream_process(&stream, Int32(COMPRESSION_STREAM_FINALIZE.rawValue))
                let produced = chunkSize - stream.dst_size
                if produced > 0 {
                    let chunk = Data(bytesNoCopy: outBuffer, count: produced, deallocator: .none)
                    try handle.write(contentsOf: chunk)
                    crc = CRC32IEEE.update(crc: crc, pointer: outBuffer, count: produced)
                    totalOutBytes += UInt64(produced)
                }
                if status == COMPRESSION_STATUS_END {
                    break
                } else if status == COMPRESSION_STATUS_OK {
                    if produced == 0 && stream.src_size == 0 {
                        throw DatabaseManagerError.invalidGzipArchive("Unexpected EOF in deflate stream")
                    }
                    continue
                } else {
                    throw DatabaseManagerError.invalidGzipArchive("Deflate stream error (\(status.rawValue))")
                }
            }
        }

        let actualCRC32 = crc ^ 0xFFFF_FFFF
        guard actualCRC32 == expectedCRC32 else {
            throw DatabaseManagerError.gzipChecksumMismatch(expected: expectedCRC32, actual: actualCRC32)
        }
        let actualISize = UInt32(truncatingIfNeeded: totalOutBytes)
        guard actualISize == expectedISize else {
            throw DatabaseManagerError.gzipSizeMismatch(expected: expectedISize, actual: actualISize)
        }
    }
}

/// Standard IEEE 802.3 CRC-32 table (polynomial 0xEDB88320) for RFC 1952 gzip integrity checks.
private enum CRC32IEEE {
    static let table: [UInt32] = {
        (0..<256).map { i -> UInt32 in
            var c = UInt32(i)
            for _ in 0..<8 {
                c = (c & 1) != 0 ? (0xEDB8_8320 ^ (c >> 1)) : (c >> 1)
            }
            return c
        }
    }()

    static func update(crc: UInt32, pointer: UnsafePointer<UInt8>, count: Int) -> UInt32 {
        var c = crc
        for i in 0..<count {
            let idx = Int((c ^ UInt32(pointer[i])) & 0xFF)
            c = table[idx] ^ (c >> 8)
        }
        return c
    }
}
