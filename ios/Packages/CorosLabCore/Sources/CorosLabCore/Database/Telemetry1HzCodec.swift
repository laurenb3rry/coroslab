import Compression
import Foundation

public enum Telemetry1HzCodecError: Error, Sendable, Equatable {
    case invalidCodec(String)
    case compressionFailed
    case decompressionFailed
    case rawLengthMismatch(expected: Int, actual: Int)
    case headerTruncated
    case channelLengthMismatch
    case deltaOverflow(Int)
    case quantizationOverflow(channel: String, value: Double)
}

/// Zero-dependency encoder/decoder for `workout_telemetry_1hz` (`codec = "col_i16_deflate_v1"`).
///
/// Exact binary layout (little-endian, raw RFC 1951 deflate via Apple `COMPRESSION_ZLIB`):
/// - Header (12 bytes): `UInt32 sampleCount`, `Int64 t0UtcEpoch`
/// - Channel 0:  `dt_rel_sec`          Int16[N]  (0 for i=0, ts[i]-ts[i-1] for i>0)
/// - Channel 1:  `heart_rate`          Int16[N]  (*1,   sentinel Int16.min)
/// - Channel 2:  `speed_mps`           Int16[N]  (*100, sentinel Int16.min)
/// - Channel 3:  `effort_pace_mps`     Int16[N]  (*100, sentinel Int16.min)
/// - Channel 4:  `cadence`             Int16[N]  (*1,   sentinel Int16.min)
/// - Channel 5:  `stance_time_ms`      Int16[N]  (*10,  sentinel Int16.min)
/// - Channel 6:  `vertical_osc_mm`     Int16[N]  (*10,  sentinel Int16.min)
/// - Channel 7:  `vertical_ratio_pct`  Int16[N]  (*100, sentinel Int16.min)
/// - Channel 8:  `step_length_mm`      Int16[N]  (*1,   sentinel Int16.min)
/// - Channel 9:  `power_w`             Int16[N]  (*1,   sentinel Int16.min)
/// - Channel 10: `altitude_m`          Int16[N]  (*10,  sentinel Int16.min)
/// - Channel 11: `distance_m`          Int32[N]  (*10,  sentinel Int32.min)
/// - Channel 12: `temperature_c`       Int16[N]  (*10,  sentinel Int16.min)
///
/// Total raw byte length is always `12 + 28 * N`.
public enum Telemetry1HzCodec: Sendable {
    public static let codecName = "col_i16_deflate_v1"
    public static let headerByteLength = 12
    public static let bytesPerSample = 28

    public struct EncodedBlob: Sendable, Equatable {
        public let sampleCount: Int
        public let rawByteLength: Int
        public let codec: String
        public let blob: Data

        public init(sampleCount: Int, rawByteLength: Int, codec: String = Telemetry1HzCodec.codecName, blob: Data) {
            self.sampleCount = sampleCount
            self.rawByteLength = rawByteLength
            self.codec = codec
            self.blob = blob
        }
    }

    public static func encode(_ series: Telemetry1HzSeries) throws -> EncodedBlob {
        let n = series.count
        guard series.dtRelSec.count == n,
              series.heartRateBpm.count == n,
              series.speedMps.count == n,
              series.effortPaceMps.count == n,
              series.cadence.count == n,
              series.stanceTimeMs.count == n,
              series.verticalOscMm.count == n,
              series.verticalRatioPct.count == n,
              series.stepLengthMm.count == n,
              series.powerW.count == n,
              series.altitudeM.count == n,
              series.distanceM.count == n,
              series.temperatureC.count == n
        else {
            throw Telemetry1HzCodecError.channelLengthMismatch
        }

        let rawLength = headerByteLength + n * bytesPerSample
        var raw = Data(capacity: rawLength)

        appendLE(UInt32(n), to: &raw)
        appendLE(series.t0UtcEpoch, to: &raw)

        if n > 0 {
            for dt in series.dtRelSec {
                if dt == Int16.min {
                    throw Telemetry1HzCodecError.deltaOverflow(Int(dt))
                }
                appendLE(dt, to: &raw)
            }

            try appendInt16Channel(series.heartRateBpm, scale: 1.0, name: "heart_rate", to: &raw)
            try appendInt16Channel(series.speedMps, scale: 100.0, name: "speed_mps", to: &raw)
            try appendInt16Channel(series.effortPaceMps, scale: 100.0, name: "effort_pace_mps", to: &raw)
            try appendInt16Channel(series.cadence, scale: 1.0, name: "cadence", to: &raw)
            try appendInt16Channel(series.stanceTimeMs, scale: 10.0, name: "stance_time_ms", to: &raw)
            try appendInt16Channel(series.verticalOscMm, scale: 10.0, name: "vertical_osc_mm", to: &raw)
            try appendInt16Channel(series.verticalRatioPct, scale: 100.0, name: "vertical_ratio_pct", to: &raw)
            try appendInt16Channel(series.stepLengthMm, scale: 1.0, name: "step_length_mm", to: &raw)
            try appendInt16Channel(series.powerW, scale: 1.0, name: "power_w", to: &raw)
            try appendInt16Channel(series.altitudeM, scale: 10.0, name: "altitude_m", to: &raw)
            try appendInt32Channel(series.distanceM, scale: 10.0, name: "distance_m", to: &raw)
            try appendInt16Channel(series.temperatureC, scale: 10.0, name: "temperature_c", to: &raw)
        }

        guard raw.count == rawLength else {
            throw Telemetry1HzCodecError.rawLengthMismatch(expected: rawLength, actual: raw.count)
        }

        let compressed = try rawDeflateCompress(raw)
        return EncodedBlob(sampleCount: n, rawByteLength: rawLength, codec: codecName, blob: compressed)
    }

    public static func decode(
        blob: Data,
        expectedRawByteLength: Int,
        codec: String = Telemetry1HzCodec.codecName
    ) throws -> Telemetry1HzSeries {
        guard codec == codecName else {
            throw Telemetry1HzCodecError.invalidCodec(codec)
        }
        guard expectedRawByteLength >= headerByteLength else {
            throw Telemetry1HzCodecError.headerTruncated
        }

        let raw = try rawDeflateDecompress(blob, expectedLength: expectedRawByteLength)
        guard raw.count == expectedRawByteLength else {
            throw Telemetry1HzCodecError.rawLengthMismatch(expected: expectedRawByteLength, actual: raw.count)
        }

        return try raw.withUnsafeBytes { buf -> Telemetry1HzSeries in
            guard buf.count >= headerByteLength else {
                throw Telemetry1HzCodecError.headerTruncated
            }

            let sampleCountU32 = readLE(UInt32.self, from: buf, at: 0)
            let n = Int(sampleCountU32)
            let t0 = readLE(Int64.self, from: buf, at: 4)

            let expectedFromHeader = headerByteLength + n * bytesPerSample
            guard buf.count == expectedFromHeader else {
                throw Telemetry1HzCodecError.rawLengthMismatch(expected: expectedFromHeader, actual: buf.count)
            }

            if n == 0 {
                return Telemetry1HzSeries(
                    t0UtcEpoch: t0,
                    dtRelSec: [],
                    tRelSec: [],
                    heartRateBpm: [],
                    speedMps: [],
                    effortPaceMps: [],
                    cadence: [],
                    stanceTimeMs: [],
                    verticalOscMm: [],
                    verticalRatioPct: [],
                    stepLengthMm: [],
                    powerW: [],
                    altitudeM: [],
                    distanceM: [],
                    temperatureC: []
                )
            }

            var offset = headerByteLength

            var dtRel = [Int16](repeating: 0, count: n)
            var tRel = [Int](repeating: 0, count: n)
            var runningSec = 0
            for i in 0..<n {
                let dt = readLE(Int16.self, from: buf, at: offset)
                offset += 2
                dtRel[i] = dt
                runningSec += Int(dt)
                tRel[i] = runningSec
            }

            let hr = readInt16Channel(count: n, scale: 1.0, from: buf, offset: &offset)
            let speed = readInt16Channel(count: n, scale: 100.0, from: buf, offset: &offset)
            let effort = readInt16Channel(count: n, scale: 100.0, from: buf, offset: &offset)
            let cadence = readInt16Channel(count: n, scale: 1.0, from: buf, offset: &offset)
            let stance = readInt16Channel(count: n, scale: 10.0, from: buf, offset: &offset)
            let vosc = readInt16Channel(count: n, scale: 10.0, from: buf, offset: &offset)
            let vratio = readInt16Channel(count: n, scale: 100.0, from: buf, offset: &offset)
            let stepLen = readInt16Channel(count: n, scale: 1.0, from: buf, offset: &offset)
            let power = readInt16Channel(count: n, scale: 1.0, from: buf, offset: &offset)
            let alt = readInt16Channel(count: n, scale: 10.0, from: buf, offset: &offset)
            let dist = readInt32Channel(count: n, scale: 10.0, from: buf, offset: &offset)
            let temp = readInt16Channel(count: n, scale: 10.0, from: buf, offset: &offset)

            guard offset == buf.count else {
                throw Telemetry1HzCodecError.rawLengthMismatch(expected: buf.count, actual: offset)
            }

            return Telemetry1HzSeries(
                t0UtcEpoch: t0,
                dtRelSec: dtRel,
                tRelSec: tRel,
                heartRateBpm: hr,
                speedMps: speed,
                effortPaceMps: effort,
                cadence: cadence,
                stanceTimeMs: stance,
                verticalOscMm: vosc,
                verticalRatioPct: vratio,
                stepLengthMm: stepLen,
                powerW: power,
                altitudeM: alt,
                distanceM: dist,
                temperatureC: temp
            )
        }
    }

    // MARK: - Raw Deflate (RFC 1951) via Apple Compression

    public static func rawDeflateCompress(_ input: Data) throws -> Data {
        if input.isEmpty {
            // Minimal valid empty raw deflate block
            return Data([0x03, 0x00])
        }
        let dstCapacity = max(input.count + 256, 4096)
        var dst = Data(count: dstCapacity)
        let written: Int = dst.withUnsafeMutableBytes { dstBuf in
            input.withUnsafeBytes { srcBuf in
                guard let dstPtr = dstBuf.baseAddress?.assumingMemoryBound(to: UInt8.self),
                      let srcPtr = srcBuf.baseAddress?.assumingMemoryBound(to: UInt8.self)
                else {
                    return 0
                }
                return compression_encode_buffer(
                    dstPtr,
                    dstCapacity,
                    srcPtr,
                    input.count,
                    nil,
                    COMPRESSION_ZLIB
                )
            }
        }
        guard written > 0 else {
            throw Telemetry1HzCodecError.compressionFailed
        }
        dst.count = written
        return dst
    }

    public static func rawDeflateDecompress(_ input: Data, expectedLength: Int) throws -> Data {
        guard !input.isEmpty else {
            throw Telemetry1HzCodecError.decompressionFailed
        }
        // Try fast single-shot decode when expectedLength is known
        let capacity = max(expectedLength + 64, 1024)
        var dst = Data(count: capacity)
        let decodedSize: Int = dst.withUnsafeMutableBytes { dstBuf in
            input.withUnsafeBytes { srcBuf in
                guard let dstPtr = dstBuf.baseAddress?.assumingMemoryBound(to: UInt8.self),
                      let srcPtr = srcBuf.baseAddress?.assumingMemoryBound(to: UInt8.self)
                else {
                    return 0
                }
                return compression_decode_buffer(
                    dstPtr,
                    capacity,
                    srcPtr,
                    input.count,
                    nil,
                    COMPRESSION_ZLIB
                )
            }
        }
        if decodedSize == expectedLength {
            dst.count = decodedSize
            return dst
        }
        // Fallback to streaming decoder if buffer was exact or larger
        return try rawDeflateStreamDecompress(input)
    }

    public static func rawDeflateStreamDecompress(_ input: Data) throws -> Data {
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
            throw Telemetry1HzCodecError.decompressionFailed
        }
        defer { compression_stream_destroy(&stream) }

        let chunkSize = 65_536
        let outBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: chunkSize)
        defer { outBuffer.deallocate() }

        var output = Data()
        try input.withUnsafeBytes { rawSrc in
            guard let srcBase = rawSrc.baseAddress?.assumingMemoryBound(to: UInt8.self) else {
                throw Telemetry1HzCodecError.decompressionFailed
            }
            stream.src_ptr = srcBase
            stream.src_size = rawSrc.count

            while true {
                stream.dst_ptr = outBuffer
                stream.dst_size = chunkSize
                let status = compression_stream_process(&stream, Int32(COMPRESSION_STREAM_FINALIZE.rawValue))
                let produced = chunkSize - stream.dst_size
                if produced > 0 {
                    output.append(outBuffer, count: produced)
                }
                if status == COMPRESSION_STATUS_END {
                    break
                } else if status == COMPRESSION_STATUS_OK {
                    if produced == 0 && stream.src_size == 0 {
                        throw Telemetry1HzCodecError.decompressionFailed
                    }
                    continue
                } else {
                    throw Telemetry1HzCodecError.decompressionFailed
                }
            }
        }
        return output
    }

    // MARK: - Little-Endian Channel Helpers

    @inline(__always)
    private static func appendLE<T: FixedWidthInteger>(_ value: T, to data: inout Data) {
        var le = value.littleEndian
        withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
    }

    @inline(__always)
    private static func readLE<T: FixedWidthInteger>(_ type: T.Type, from buf: UnsafeRawBufferPointer, at offset: Int) -> T {
        var rawValue: T = 0
        withUnsafeMutableBytes(of: &rawValue) { dst in
            dst.copyMemory(from: UnsafeRawBufferPointer(rebasing: buf[offset..<(offset + MemoryLayout<T>.size)]))
        }
        return T(littleEndian: rawValue)
    }

    private static func appendInt16Channel(
        _ values: [Double?],
        scale: Double,
        name: String,
        to data: inout Data
    ) throws {
        for v in values {
            guard let val = v, val.isFinite else {
                appendLE(Int16.min, to: &data)
                continue
            }
            let scaled = (val * scale).rounded(.toNearestOrEven)
            guard scaled > Double(Int16.min) && scaled <= Double(Int16.max) else {
                throw Telemetry1HzCodecError.quantizationOverflow(channel: name, value: val)
            }
            appendLE(Int16(scaled), to: &data)
        }
    }

    private static func appendInt32Channel(
        _ values: [Double?],
        scale: Double,
        name: String,
        to data: inout Data
    ) throws {
        for v in values {
            guard let val = v, val.isFinite else {
                appendLE(Int32.min, to: &data)
                continue
            }
            let scaled = (val * scale).rounded(.toNearestOrEven)
            guard scaled > Double(Int32.min) && scaled <= Double(Int32.max) else {
                throw Telemetry1HzCodecError.quantizationOverflow(channel: name, value: val)
            }
            appendLE(Int32(scaled), to: &data)
        }
    }

    private static func readInt16Channel(
        count: Int,
        scale: Double,
        from buf: UnsafeRawBufferPointer,
        offset: inout Int
    ) -> [Double?] {
        var out = [Double?](repeating: nil, count: count)
        for i in 0..<count {
            let v = readLE(Int16.self, from: buf, at: offset)
            offset += 2
            if v != Int16.min {
                out[i] = Double(v) / scale
            }
        }
        return out
    }

    private static func readInt32Channel(
        count: Int,
        scale: Double,
        from buf: UnsafeRawBufferPointer,
        offset: inout Int
    ) -> [Double?] {
        var out = [Double?](repeating: nil, count: count)
        for i in 0..<count {
            let v = readLE(Int32.self, from: buf, at: offset)
            offset += 4
            if v != Int32.min {
                out[i] = Double(v) / scale
            }
        }
        return out
    }
}
