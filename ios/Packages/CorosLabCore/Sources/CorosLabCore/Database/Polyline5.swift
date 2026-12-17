import Foundation

/// Google Polyline5 encoder/decoder and iterative Ramer-Douglas-Peucker GPS simplification.
public enum Polyline5: Sendable {
    /// Default simplification threshold (~8.5 m at San Francisco latitude), matching `export_ios_seed.py`.
    public static let defaultEpsilonDegrees: Double = 0.00008

    public struct SimplifiedPolyline: Sendable, Equatable {
        public let polyline5: String
        public let rawCount: Int
        public let reducedCount: Int
        public let bbox: GPSBoundingBox

        public init(polyline5: String, rawCount: Int, reducedCount: Int, bbox: GPSBoundingBox) {
            self.polyline5 = polyline5
            self.rawCount = rawCount
            self.reducedCount = reducedCount
            self.bbox = bbox
        }
    }

    /// Simplifies GPS points using iterative Ramer-Douglas-Peucker and encodes as Google Polyline5.
    /// Returns `nil` if fewer than 2 finite GPS points are supplied.
    public static func simplifyAndEncode(
        _ points: [GPSPoint],
        epsilon: Double = defaultEpsilonDegrees
    ) -> SimplifiedPolyline? {
        let valid = points.filter {
            $0.lat.isFinite && $0.lon.isFinite
                && abs($0.lat) <= 90.0 && abs($0.lon) <= 180.0
                && !($0.lat == 0.0 && $0.lon == 0.0)
        }
        guard valid.count >= 2 else { return nil }

        var minLat = valid[0].lat
        var maxLat = valid[0].lat
        var minLon = valid[0].lon
        var maxLon = valid[0].lon
        for p in valid {
            if p.lat < minLat { minLat = p.lat }
            if p.lat > maxLat { maxLat = p.lat }
            if p.lon < minLon { minLon = p.lon }
            if p.lon > maxLon { maxLon = p.lon }
        }

        let reduced = rdpSimplify(valid, epsilon: epsilon)
        let encoded = encode(reduced)
        let bbox = GPSBoundingBox(minLat: minLat, maxLat: maxLat, minLon: minLon, maxLon: maxLon)
        return SimplifiedPolyline(
            polyline5: encoded,
            rawCount: valid.count,
            reducedCount: reduced.count,
            bbox: bbox
        )
    }

    /// Iterative Ramer-Douglas-Peucker polyline simplification matching `export_ios_seed.py`.
    public static func rdpSimplify(
        _ points: [GPSPoint],
        epsilon: Double = defaultEpsilonDegrees
    ) -> [GPSPoint] {
        let n = points.count
        guard n > 2 else { return points }

        var keep = [Bool](repeating: false, count: n)
        keep[0] = true
        keep[n - 1] = true

        var stack: [(Int, Int)] = [(0, n - 1)]
        let epsSq = epsilon * epsilon

        while let (start, end) = stack.popLast() {
            if end - start <= 1 { continue }
            let p0 = points[start]
            let p1 = points[end]
            let dx = p1.lat - p0.lat
            let dy = p1.lon - p0.lon
            let segLenSq = dx * dx + dy * dy

            var bestIdx = start + 1
            var bestDistSq = -1.0

            for idx in (start + 1)..<end {
                let p = points[idx]
                let distSq: Double
                if segLenSq == 0.0 {
                    let ddx = p.lat - p0.lat
                    let ddy = p.lon - p0.lon
                    distSq = ddx * ddx + ddy * ddy
                } else {
                    var t = ((p.lat - p0.lat) * dx + (p.lon - p0.lon) * dy) / segLenSq
                    if t < 0.0 { t = 0.0 }
                    else if t > 1.0 { t = 1.0 }
                    let projX = p0.lat + t * dx
                    let projY = p0.lon + t * dy
                    let ddx = p.lat - projX
                    let ddy = p.lon - projY
                    distSq = ddx * ddx + ddy * ddy
                }
                if distSq > bestDistSq {
                    bestDistSq = distSq
                    bestIdx = idx
                }
            }

            if bestDistSq > epsSq {
                keep[bestIdx] = true
                stack.append((start, bestIdx))
                stack.append((bestIdx, end))
            }
        }

        var result: [GPSPoint] = []
        result.reserveCapacity(n / 4)
        for i in 0..<n where keep[i] {
            result.append(points[i])
        }
        return result
    }

    public static func encode(_ points: [GPSPoint]) -> String {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(points.count * 8)

        var prevLat = 0
        var prevLon = 0
        for p in points {
            let ilat = Int((p.lat * 1e5).rounded(.toNearestOrEven))
            let ilon = Int((p.lon * 1e5).rounded(.toNearestOrEven))
            encodeSignedVarint(ilat - prevLat, into: &bytes)
            encodeSignedVarint(ilon - prevLon, into: &bytes)
            prevLat = ilat
            prevLon = ilon
        }
        return String(decoding: bytes, as: UTF8.self)
    }

    public static func decode(_ encoded: String) -> [GPSPoint] {
        let bytes = Array(encoded.utf8)
        let n = bytes.count
        var idx = 0
        var lat = 0
        var lon = 0
        var points: [GPSPoint] = []

        while idx < n {
            guard let dLat = decodeSignedVarint(bytes: bytes, idx: &idx),
                  let dLon = decodeSignedVarint(bytes: bytes, idx: &idx)
            else {
                break
            }
            lat += dLat
            lon += dLon
            points.append(GPSPoint(lat: Double(lat) / 1e5, lon: Double(lon) / 1e5))
        }
        return points
    }

    private static func encodeSignedVarint(_ value: Int, into out: inout [UInt8]) {
        var v = value < 0 ? ~(value << 1) : (value << 1)
        while v >= 0x20 {
            out.append(UInt8((0x20 | (v & 0x1F)) + 63))
            v >>= 5
        }
        out.append(UInt8(v + 63))
    }

    private static func decodeSignedVarint(bytes: [UInt8], idx: inout Int) -> Int? {
        var shift = 0
        var result = 0
        while idx < bytes.count {
            let raw = Int(bytes[idx]) - 63
            idx += 1
            if raw < 0 { return nil }
            result |= (raw & 0x1F) << shift
            shift += 5
            if raw < 0x20 {
                return (result & 1) != 0 ? ~(result >> 1) : (result >> 1)
            }
        }
        return nil
    }
}
