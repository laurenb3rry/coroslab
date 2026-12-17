import Foundation

public enum FitDecodeError: Error, Sendable, Equatable {
    case fileTooShort
    case invalidHeaderSize(Int)
    case invalidSignature
    case headerCrcMismatch(expected: UInt16, actual: UInt16)
    case fileCrcMismatch(expected: UInt16, actual: UInt16)
    case truncatedDataSection
    case missingDefinition(localMessageType: UInt8)
    case noTimestampedRecords
}

public struct FitParseWarning: Sendable, Equatable {
    public let offset: Int
    public let globalMessageNumber: UInt16
    public let fieldNumber: UInt8
    public let message: String

    public init(offset: Int, globalMessageNumber: UInt16, fieldNumber: UInt8, message: String) {
        self.offset = offset
        self.globalMessageNumber = globalMessageNumber
        self.fieldNumber = fieldNumber
        self.message = message
    }
}

public struct FitRecordSample: Sendable, Equatable {
    public let tsUtcEpoch: Int64
    public let lat: Double?
    public let lon: Double?
    public let heartRateBpm: Double?
    public let speedMps: Double?
    public let effortPaceMps: Double?
    public let cadence: Double?
    public let stanceTimeMs: Double?
    public let verticalOscMm: Double?
    public let verticalRatioPct: Double?
    public let stepLengthMm: Double?
    public let powerW: Double?
    public let altitudeM: Double?
    public let distanceM: Double?
    public let temperatureC: Double?
}

public struct FitLapSummary: Sendable, Equatable {
    public let lapIndex: Int
    public let startUtcEpoch: Int64?
    public let endUtcEpoch: Int64?
    public let totalElapsedSec: Double?
    public let totalTimerSec: Double?
    public let totalDistanceM: Double?
    public let avgSpeedMps: Double?
    public let avgEffortPaceMps: Double?
    public let avgHeartRateBpm: Double?
    public let maxHeartRateBpm: Double?
    public let avgCadence: Double?
    public let totalAscentM: Double?
    public let totalDescentM: Double?
    public let totalCaloriesKcal: Double?
}

public struct FitSessionSummary: Sendable, Equatable {
    public let startUtcEpoch: Int64?
    public let timestampUtcEpoch: Int64?
    public let rawSportCode: UInt8?
    public let rawSubSportCode: UInt8?
    public let sportName: String
    public let subSport: SportSubType
    public let totalElapsedSec: Double?
    public let totalTimerSec: Double?
    public let totalDistanceM: Double?
    public let totalCaloriesKcal: Double?
    public let totalAscentM: Double?
    public let totalDescentM: Double?
    public let avgSpeedMps: Double?
    public let avgEffortPaceMps: Double?
    public let avgHeartRateBpm: Double?
    public let maxHeartRateBpm: Double?
    public let avgCadence: Double?
    public let avgTemperatureC: Double?
}

public struct FitActivityHeader: Sendable, Equatable {
    public let timestampUtcEpoch: Int64?
    public let localTimestampFitEpoch: Int64?
    public let inferredTzOffsetMin: Int?
    public let totalTimerSec: Double?
}

public struct DecodedFitFile: Sendable, Equatable {
    public let session: FitSessionSummary?
    public let activity: FitActivityHeader?
    public let laps: [FitLapSummary]
    public let records: [FitRecordSample]
    public let warnings: [FitParseWarning]

    public var sportSubType: SportSubType {
        session?.subSport ?? .other
    }

    public var sportName: String {
        session?.sportName ?? "other"
    }

    /// Converts decoded 1-Hz records into a `Telemetry1HzSeries` ready for `Telemetry1HzCodec` and on-device analytics.
    public func makeTelemetry1HzSeries() -> Telemetry1HzSeries {
        let sorted = ensureChronological(records)
        guard let first = sorted.first else {
            return Telemetry1HzSeries(
                t0UtcEpoch: 0,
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
        let n = sorted.count
        let t0 = first.tsUtcEpoch
        var dtRel = [Int16](repeating: 0, count: n)
        var tRel = [Int](repeating: 0, count: n)
        var hr = [Double?](repeating: nil, count: n)
        var speed = [Double?](repeating: nil, count: n)
        var effort = [Double?](repeating: nil, count: n)
        var cad = [Double?](repeating: nil, count: n)
        var stance = [Double?](repeating: nil, count: n)
        var vosc = [Double?](repeating: nil, count: n)
        var vratio = [Double?](repeating: nil, count: n)
        var stepLen = [Double?](repeating: nil, count: n)
        var power = [Double?](repeating: nil, count: n)
        var alt = [Double?](repeating: nil, count: n)
        var dist = [Double?](repeating: nil, count: n)
        var temp = [Double?](repeating: nil, count: n)

        for i in 0..<n {
            let r = sorted[i]
            if i > 0 {
                let rawDt = r.tsUtcEpoch - sorted[i - 1].tsUtcEpoch
                let clamped = max(Int64(-32767), min(Int64(32767), rawDt))
                dtRel[i] = Int16(clamped)
                tRel[i] = Int(r.tsUtcEpoch - t0)
            }
            hr[i] = r.heartRateBpm
            speed[i] = r.speedMps
            effort[i] = r.effortPaceMps
            cad[i] = r.cadence
            stance[i] = r.stanceTimeMs
            vosc[i] = r.verticalOscMm
            vratio[i] = r.verticalRatioPct
            stepLen[i] = r.stepLengthMm
            power[i] = r.powerW
            alt[i] = r.altitudeM
            dist[i] = r.distanceM
            temp[i] = r.temperatureC
        }

        return Telemetry1HzSeries(
            t0UtcEpoch: t0,
            dtRelSec: dtRel,
            tRelSec: tRel,
            heartRateBpm: hr,
            speedMps: speed,
            effortPaceMps: effort,
            cadence: cad,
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

    public func makeGPSPolyline(epsilon: Double = Polyline5.defaultEpsilonDegrees) -> Polyline5.SimplifiedPolyline? {
        let pts = records.compactMap { r -> GPSPoint? in
            guard let lat = r.lat, let lon = r.lon else { return nil }
            return GPSPoint(lat: lat, lon: lon)
        }
        return Polyline5.simplifyAndEncode(pts, epsilon: epsilon)
    }

    /// Builds a `WorkoutUpsertRecord` with exact Banister `trimp_exp` and Karvonen zones matching `parse_fit.py`.
    public func makeWorkoutUpsertRecord(
        workoutId: String,
        locationName: String? = nil,
        sportTypeCode: Int? = nil,
        tzOffsetMinFallback: Int = -480,
        hrMaxCalibBpm: Double = 198.0,
        hrRestCalibBpm: Double = 54.0
    ) -> WorkoutUpsertRecord {
        let sorted = ensureChronological(records)
        let firstTs = sorted.first?.tsUtcEpoch ?? session?.startUtcEpoch ?? 0
        let lastTs = sorted.last?.tsUtcEpoch ?? session?.timestampUtcEpoch ?? firstTs

        let startUtc = session?.startUtcEpoch ?? firstTs
        let elapsed: Double
        let endUtc: Int64
        if let e = session?.totalElapsedSec, e > 0 {
            elapsed = e
            endUtc = max(lastTs, startUtc + Int64(e.rounded()))
        } else if let sEnd = session?.timestampUtcEpoch, sEnd >= startUtc {
            endUtc = max(lastTs, sEnd)
            elapsed = Double(endUtc - startUtc)
        } else {
            endUtc = lastTs
            elapsed = Double(max(0, endUtc - startUtc))
        }

        // Compute dt_sec (first = 1.0, subsequent clamped [0, 10])
        var dtSec = [Double](repeating: 1.0, count: sorted.count)
        for i in 1..<sorted.count {
            let d = Double(sorted[i].tsUtcEpoch - sorted[i - 1].tsUtcEpoch)
            dtSec[i] = min(10.0, max(0.0, d))
        }
        let sumDt = dtSec.reduce(0.0, +)
        let durationSec = (session?.totalTimerSec).flatMap { $0 > 0 ? $0 : nil } ?? sumDt

        // Banister TRIMP & Karvonen HRR zones
        var z12 = 0.0
        var z3 = 0.0
        var z45 = 0.0
        var trimp = 0.0
        var hrSum = 0.0
        var hrW = 0.0
        var hrMaxObs: Double?
        var hrMinObs: Double?
        let denom = max(1.0, hrMaxCalibBpm - hrRestCalibBpm)

        for i in 0..<sorted.count {
            let dt = dtSec[i]
            if let hr = sorted[i].heartRateBpm, hr >= 30.0, hr <= 215.0 {
                hrSum += hr * dt
                hrW += dt
                if hrMaxObs == nil || hr > hrMaxObs! { hrMaxObs = hr }
                if hrMinObs == nil || hr < hrMinObs! { hrMinObs = hr }
                let hrr = min(1.2, max(0.0, (hr - hrRestCalibBpm) / denom))
                trimp += (dt / 60.0) * hrr * 0.64 * exp(1.92 * hrr)
                if hrr < 0.70 {
                    z12 += dt
                } else if hrr < 0.80 {
                    z3 += dt
                } else {
                    z45 += dt
                }
            }
        }

        func weightedMean(_ extract: (FitRecordSample) -> Double?) -> Double? {
            var num = 0.0
            var den = 0.0
            for i in 0..<sorted.count {
                if let v = extract(sorted[i]), v.isFinite {
                    num += v * dtSec[i]
                    den += dtSec[i]
                }
            }
            return den > 0 ? num / den : nil
        }

        let validGPS = sorted.compactMap { r -> (Double, Double)? in
            guard let lat = r.lat, let lon = r.lon else { return nil }
            return (lat, lon)
        }
        let isOutdoor = validGPS.count >= 10
        let firstGPS = validGPS.first

        let temps = sorted.compactMap(\.temperatureC)
        let minRecTemp = temps.min()
        let avgTemp: Double? = !temps.isEmpty
            ? temps.reduce(0.0, +) / Double(temps.count)
            : session?.avgTemperatureC

        let tzOffset = activity?.inferredTzOffsetMin ?? tzOffsetMinFallback
        let tz = WatchClock.timeZone(offsetMinutes: tzOffset)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = tz
        let startDate = Date(timeIntervalSince1970: Double(startUtc))
        let comps = cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: startDate)
        let localDate = String(format: "%04d-%02d-%02d", comps.year ?? 1970, comps.month ?? 1, comps.day ?? 1)
        let localStartHr = Double(comps.hour ?? 0) + Double(comps.minute ?? 0) / 60.0 + Double(comps.second ?? 0) / 3600.0
        let localEndHr = localStartHr + Double(endUtc - startUtc) / 3600.0

        let targetSleepBioDate: String
        if localStartHr >= 4.0, let nextDay = cal.date(byAdding: .day, value: 1, to: startDate) {
            let nc = cal.dateComponents([.year, .month, .day], from: nextDay)
            targetSleepBioDate = String(format: "%04d-%02d-%02d", nc.year ?? 1970, nc.month ?? 1, nc.day ?? 1)
        } else {
            targetSleepBioDate = localDate
        }

        let distanceM = session?.totalDistanceM ?? sorted.compactMap(\.distanceM).last
        let sub = sportSubType

        return WorkoutUpsertRecord(
            workoutId: workoutId,
            fitPath: nil,
            sport: sportName,
            subSport: sub.rawValue,
            modality: sub.modalityGroup,
            locationName: locationName,
            sportTypeCode: sportTypeCode,
            startUtcEpoch: startUtc,
            endUtcEpoch: endUtc,
            tzName: tz.identifier,
            tzOffsetMin: tzOffset,
            localDate: localDate,
            targetSleepBioDate: targetSleepBioDate,
            localStartHr: localStartHr,
            localEndHr: localEndHr,
            durationSec: durationSec,
            elapsedSec: elapsed,
            distanceM: distanceM,
            caloriesKcal: session?.totalCaloriesKcal,
            totalAscentM: session?.totalAscentM,
            totalDescentM: session?.totalDescentM,
            avgHrBpm: hrW > 0 ? hrSum / hrW : session?.avgHeartRateBpm,
            maxHrBpm: hrMaxObs ?? session?.maxHeartRateBpm,
            minHrBpm: hrMinObs,
            hrMaxCalibBpm: hrMaxCalibBpm,
            hrRestCalibBpm: hrRestCalibBpm,
            z1Z2Sec: hrW > 0 ? z12 : nil,
            z3Sec: hrW > 0 ? z3 : nil,
            z4Z5Sec: hrW > 0 ? z45 : nil,
            trimpExp: hrW > 0 ? trimp : nil,
            avgSpeedMps: weightedMean(\.speedMps) ?? session?.avgSpeedMps,
            avgEffortPaceMps: weightedMean(\.effortPaceMps) ?? session?.avgEffortPaceMps,
            avgPowerW: weightedMean(\.powerW),
            avgCadence: weightedMean({ ($0.cadence ?? 0) > 0 ? $0.cadence : nil }) ?? session?.avgCadence,
            avgStanceTimeMs: weightedMean(\.stanceTimeMs),
            avgVerticalOscMm: weightedMean(\.verticalOscMm),
            avgVerticalRatioPct: weightedMean(\.verticalRatioPct),
            avgStepLengthMm: weightedMean(\.stepLengthMm),
            isOutdoor: isOutdoor,
            startLat: firstGPS?.0,
            startLon: firstGPS?.1,
            avgTempC: avgTemp,
            minRecordTempC: minRecTemp,
            recordCount: sorted.count,
            parseWarnings: warnings.count
        )
    }

    private func ensureChronological(_ recs: [FitRecordSample]) -> [FitRecordSample] {
        guard recs.count > 1 else { return recs }
        var isSorted = true
        for i in 1..<recs.count where recs[i].tsUtcEpoch < recs[i - 1].tsUtcEpoch {
            isSorted = false
            break
        }
        return isSorted ? recs : recs.sorted { $0.tsUtcEpoch < $1.tsUtcEpoch }
    }
}

/// Pure native Swift FIT binary protocol decoder with strict CRC-16 verification,
/// COROS malformed field-size tolerance, and COROS Developer Field `[16]` ("Effort Pace") extraction.
public enum CorosFitDecoder: Sendable {
    public static let fitEpochOffsetSeconds: Int64 = 631_065_600
    private static let semicirclesToDegrees: Double = 180.0 / 2_147_483_648.0

    private static let crcTable: [UInt16] = [
        0x0000, 0xCC01, 0xD801, 0x1400, 0xF001, 0x3C00, 0x2800, 0xE401,
        0xA001, 0x6C00, 0x7800, 0xB401, 0x5000, 0x9C01, 0x8801, 0x4400,
    ]

    private struct FieldDef {
        let number: UInt8
        let size: Int
        let baseType: UInt8
        let isMalformed: Bool
    }

    private struct DevFieldDef {
        let number: UInt8
        let size: Int
        let devDataIndex: UInt8
    }

    private struct MessageDef {
        let globalMsgNum: UInt16
        let isBigEndian: Bool
        let fields: [FieldDef]
        let devFields: [DevFieldDef]
    }

    private struct DevFieldDescriptor {
        let devDataIndex: UInt8
        let fieldNumber: UInt8
        let baseType: UInt8
        let name: String
        let units: String
    }

    public static func computeCRC16(_ bytes: UnsafeRawBufferPointer, range: Range<Int>) -> UInt16 {
        var crc: UInt16 = 0
        for i in range {
            let b = bytes[i]
            var tmp = crcTable[Int(crc & 0xF)]
            crc = (crc >> 4) & 0x0FFF
            crc = crc ^ tmp ^ crcTable[Int(b & 0xF)]

            tmp = crcTable[Int(crc & 0xF)]
            crc = (crc >> 4) & 0x0FFF
            crc = crc ^ tmp ^ crcTable[Int((b >> 4) & 0xF)]
        }
        return crc
    }

    public static func decode(_ data: Data) throws -> DecodedFitFile {
        try data.withUnsafeBytes { buf in
            guard buf.count >= 14 else {
                throw FitDecodeError.fileTooShort
            }
            let headerSize = Int(buf[0])
            guard headerSize == 12 || headerSize == 14 else {
                throw FitDecodeError.invalidHeaderSize(headerSize)
            }
            guard buf.count >= headerSize + 2 else {
                throw FitDecodeError.fileTooShort
            }
            // Signature ".FIT"
            guard buf[8] == 0x2E, buf[9] == 0x46, buf[10] == 0x49, buf[11] == 0x54 else {
                throw FitDecodeError.invalidSignature
            }

            let dataSize = Int(readUInt32(buf, at: 4, bigEndian: false))
            let dataEnd = headerSize + dataSize
            guard dataEnd + 2 <= buf.count else {
                throw FitDecodeError.truncatedDataSection
            }

            // Header CRC-16 (if 14-byte header and non-zero)
            var headerCrcValue: UInt16 = 0
            if headerSize == 14 {
                headerCrcValue = readUInt16(buf, at: 12, bigEndian: false)
                if headerCrcValue != 0 {
                    let computedHdr = computeCRC16(buf, range: 0..<12)
                    guard computedHdr == headerCrcValue else {
                        throw FitDecodeError.headerCrcMismatch(expected: headerCrcValue, actual: computedHdr)
                    }
                }
            }

            // Trailing File CRC-16
            let expectedFileCrc = readUInt16(buf, at: dataEnd, bigEndian: false)
            let crcStart = (headerSize == 14 && headerCrcValue != 0) ? headerSize : 0
            let computedFileCrc = computeCRC16(buf, range: crcStart..<dataEnd)
            guard computedFileCrc == expectedFileCrc else {
                throw FitDecodeError.fileCrcMismatch(expected: expectedFileCrc, actual: computedFileCrc)
            }

            var defs: [UInt8: MessageDef] = [:]
            var devDescriptors: [UInt16: DevFieldDescriptor] = [:] // key: (devIdx << 8) | fieldNum
            var warnings: [FitParseWarning] = []
            var records: [FitRecordSample] = []
            var laps: [FitLapSummary] = []
            var session: FitSessionSummary?
            var activity: FitActivityHeader?
            var lastTimestampFit: UInt32 = 0

            var pos = headerSize
            while pos < dataEnd {
                let recordHeader = buf[pos]
                pos += 1

                if (recordHeader & 0x80) != 0 {
                    // Compressed timestamp header
                    let lmt = (recordHeader >> 5) & 0x03
                    let timeOffset = UInt32(recordHeader & 0x1F)
                    let tsFit: UInt32
                    if timeOffset >= (lastTimestampFit & 0x1F) {
                        tsFit = (lastTimestampFit & ~0x1F) + timeOffset
                    } else {
                        tsFit = (lastTimestampFit & ~0x1F) + timeOffset + 0x20
                    }
                    lastTimestampFit = tsFit

                    guard let def = defs[lmt] else {
                        throw FitDecodeError.missingDefinition(localMessageType: lmt)
                    }
                    try parseDataMessage(
                        buf: buf,
                        pos: &pos,
                        dataEnd: dataEnd,
                        def: def,
                        compressedTimestampFit: tsFit,
                        lastTimestampFit: &lastTimestampFit,
                        devDescriptors: &devDescriptors,
                        records: &records,
                        laps: &laps,
                        session: &session,
                        activity: &activity,
                        warnings: &warnings
                    )
                } else if (recordHeader & 0x40) != 0 {
                    // Definition message
                    let hasDevFields = (recordHeader & 0x20) != 0
                    let lmt = recordHeader & 0x0F
                    guard pos + 5 <= dataEnd else { throw FitDecodeError.truncatedDataSection }

                    // byte 0 = reserved, byte 1 = architecture (0=LE, 1=BE)
                    let isBigEndian = buf[pos + 1] != 0
                    let gmn = readUInt16(buf, at: pos + 2, bigEndian: isBigEndian)
                    let numFields = Int(buf[pos + 4])
                    pos += 5

                    guard pos + numFields * 3 <= dataEnd else { throw FitDecodeError.truncatedDataSection }
                    var fields: [FieldDef] = []
                    fields.reserveCapacity(numFields)
                    for _ in 0..<numFields {
                        let fOffset = pos
                        let fNum = buf[pos]
                        let fSize = Int(buf[pos + 1])
                        let baseType = buf[pos + 2]
                        pos += 3

                        let elemSize = baseTypeByteSize(baseType)
                        let malformed = (fSize == 0) || (elemSize > 1 && (fSize % elemSize) != 0)
                        if malformed {
                            warnings.append(
                                FitParseWarning(
                                    offset: fOffset,
                                    globalMessageNumber: gmn,
                                    fieldNumber: fNum,
                                    message: "Non-multiple field size \(fSize) for baseType 0x\(String(baseType, radix: 16)) (expected multiple of \(elemSize)); advancing raw bytes"
                                )
                            )
                        }
                        fields.append(FieldDef(number: fNum, size: fSize, baseType: baseType, isMalformed: malformed))
                    }

                    var devFields: [DevFieldDef] = []
                    if hasDevFields {
                        guard pos < dataEnd else { throw FitDecodeError.truncatedDataSection }
                        let numDev = Int(buf[pos])
                        pos += 1
                        guard pos + numDev * 3 <= dataEnd else { throw FitDecodeError.truncatedDataSection }
                        devFields.reserveCapacity(numDev)
                        for _ in 0..<numDev {
                            let fNum = buf[pos]
                            let fSize = Int(buf[pos + 1])
                            let devIdx = buf[pos + 2]
                            pos += 3
                            devFields.append(DevFieldDef(number: fNum, size: fSize, devDataIndex: devIdx))
                        }
                    }

                    defs[lmt] = MessageDef(
                        globalMsgNum: gmn,
                        isBigEndian: isBigEndian,
                        fields: fields,
                        devFields: devFields
                    )
                } else {
                    // Normal data message
                    let lmt = recordHeader & 0x0F
                    guard let def = defs[lmt] else {
                        throw FitDecodeError.missingDefinition(localMessageType: lmt)
                    }
                    try parseDataMessage(
                        buf: buf,
                        pos: &pos,
                        dataEnd: dataEnd,
                        def: def,
                        compressedTimestampFit: nil,
                        lastTimestampFit: &lastTimestampFit,
                        devDescriptors: &devDescriptors,
                        records: &records,
                        laps: &laps,
                        session: &session,
                        activity: &activity,
                        warnings: &warnings
                    )
                }
            }

            guard !records.isEmpty else {
                throw FitDecodeError.noTimestampedRecords
            }

            return DecodedFitFile(
                session: session,
                activity: activity,
                laps: laps,
                records: records,
                warnings: warnings
            )
        }
    }

    // MARK: - Data Message Parsing

    private static func parseDataMessage(
        buf: UnsafeRawBufferPointer,
        pos: inout Int,
        dataEnd: Int,
        def: MessageDef,
        compressedTimestampFit: UInt32?,
        lastTimestampFit: inout UInt32,
        devDescriptors: inout [UInt16: DevFieldDescriptor],
        records: inout [FitRecordSample],
        laps: inout [FitLapSummary],
        session: inout FitSessionSummary?,
        activity: inout FitActivityHeader?,
        warnings: inout [FitParseWarning]
    ) throws {
        let totalFieldBytes = def.fields.reduce(0) { $0 + $1.size } + def.devFields.reduce(0) { $0 + $1.size }
        guard pos + totalFieldBytes <= dataEnd else {
            throw FitDecodeError.truncatedDataSection
        }

        switch def.globalMsgNum {
        case 206: // field_description
            var devIdx: UInt8?
            var fNum: UInt8?
            var baseType: UInt8 = 0x88
            var name = ""
            var units = ""
            for f in def.fields {
                let fPos = pos
                pos += f.size
                if f.isMalformed { continue }
                switch f.number {
                case 0: devIdx = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType)
                case 1: fNum = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType)
                case 2:
                    if let bt = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType) {
                        baseType = bt
                    }
                case 3: name = readFitString(buf, at: fPos, size: f.size)
                case 8: units = readFitString(buf, at: fPos, size: f.size)
                default: break
                }
            }
            for df in def.devFields { pos += df.size }
            if let d = devIdx, let fn = fNum {
                let key = (UInt16(d) << 8) | UInt16(fn)
                devDescriptors[key] = DevFieldDescriptor(
                    devDataIndex: d,
                    fieldNumber: fn,
                    baseType: baseType,
                    name: name,
                    units: units
                )
            }

        case 20: // record
            var tsFit: UInt32? = compressedTimestampFit
            var lat: Double?
            var lon: Double?
            var hr: Double?
            var speed: Double?
            var enhSpeed: Double?
            var effortPace: Double?
            var cadence: Double?
            var stance: Double?
            var vosc: Double?
            var vratio: Double?
            var stepLen: Double?
            var power: Double?
            var alt: Double?
            var enhAlt: Double?
            var dist: Double?
            var temp: Double?

            for f in def.fields {
                let fPos = pos
                pos += f.size
                if f.isMalformed { continue }
                switch f.number {
                case 253:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        tsFit = v
                        lastTimestampFit = v
                    }
                case 0:
                    if let v = readValidInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        lat = Double(v) * semicirclesToDegrees
                    }
                case 1:
                    if let v = readValidInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        lon = Double(v) * semicirclesToDegrees
                    }
                case 2:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        alt = Double(v) / 5.0 - 500.0
                    }
                case 3:
                    if let v = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType), v > 0 {
                        hr = Double(v)
                    }
                case 4:
                    if let v = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType) {
                        cadence = Double(v)
                    }
                case 5:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        dist = Double(v) / 100.0
                    }
                case 6:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        speed = Double(v) / 1000.0
                    }
                case 7:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        power = Double(v)
                    }
                case 13:
                    if let v = readValidInt8(buf, at: fPos, size: f.size, baseType: f.baseType) {
                        let c = Double(v)
                        if c >= -40.0 && c <= 70.0 { temp = c }
                    }
                case 39:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian), v > 0 {
                        vosc = Double(v) / 10.0
                    }
                case 41:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian), v > 0 {
                        stance = Double(v) / 10.0
                    }
                case 73:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        enhSpeed = Double(v) / 1000.0
                    }
                case 78:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        enhAlt = Double(v) / 5.0 - 500.0
                    }
                case 83:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian), v > 0 {
                        vratio = Double(v) / 100.0
                    }
                case 85:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian), v > 0 {
                        stepLen = Double(v) / 10.0
                    }
                default:
                    break
                }
            }

            for df in def.devFields {
                let fPos = pos
                pos += df.size
                if let ep = extractEffortPace(buf: buf, at: fPos, df: df, bigEndian: def.isBigEndian, descriptors: devDescriptors) {
                    effortPace = ep
                }
            }

            guard let tsVal = tsFit else {
                warnings.append(
                    FitParseWarning(
                        offset: pos,
                        globalMessageNumber: 20,
                        fieldNumber: 253,
                        message: "Record message missing timestamp; skipped"
                    )
                )
                return
            }

            // Reject (0,0) sentinel or out-of-range GPS coordinates
            if let la = lat, let lo = lon {
                if (la == 0.0 && lo == 0.0) || abs(la) > 90.0 || abs(lo) > 180.0 {
                    lat = nil
                    lon = nil
                }
            } else {
                lat = nil
                lon = nil
            }

            records.append(
                FitRecordSample(
                    tsUtcEpoch: Int64(tsVal) + fitEpochOffsetSeconds,
                    lat: lat,
                    lon: lon,
                    heartRateBpm: hr,
                    speedMps: enhSpeed ?? speed,
                    effortPaceMps: effortPace,
                    cadence: cadence,
                    stanceTimeMs: stance,
                    verticalOscMm: vosc,
                    verticalRatioPct: vratio,
                    stepLengthMm: stepLen,
                    powerW: power,
                    altitudeM: enhAlt ?? alt,
                    distanceM: dist,
                    temperatureC: temp
                )
            )

        case 19: // lap
            var tsFit: UInt32? = compressedTimestampFit
            var startFit: UInt32?
            var elapsed: Double?
            var timer: Double?
            var dist: Double?
            var speed: Double?
            var enhSpeed: Double?
            var effortPace: Double?
            var avgHr: Double?
            var maxHr: Double?
            var avgCad: Double?
            var ascent: Double?
            var descent: Double?
            var calories: Double?

            for f in def.fields {
                let fPos = pos
                pos += f.size
                if f.isMalformed { continue }
                switch f.number {
                case 253:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        tsFit = v
                        lastTimestampFit = v
                    }
                case 2:
                    startFit = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian)
                case 7:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        elapsed = Double(v) / 1000.0
                    }
                case 8:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        timer = Double(v) / 1000.0
                    }
                case 9:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        dist = Double(v) / 100.0
                    }
                case 11:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        calories = Double(v)
                    }
                case 13:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        speed = Double(v) / 1000.0
                    }
                case 15:
                    if let v = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType), v > 0 {
                        avgHr = Double(v)
                    }
                case 16:
                    if let v = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType), v > 0 {
                        maxHr = Double(v)
                    }
                case 17:
                    if let v = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType) {
                        avgCad = Double(v)
                    }
                case 21:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        ascent = Double(v)
                    }
                case 22:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        descent = Double(v)
                    }
                case 110:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        enhSpeed = Double(v) / 1000.0
                    }
                default:
                    break
                }
            }

            for df in def.devFields {
                let fPos = pos
                pos += df.size
                if let ep = extractEffortPace(buf: buf, at: fPos, df: df, bigEndian: def.isBigEndian, descriptors: devDescriptors) {
                    effortPace = ep
                }
            }

            laps.append(
                FitLapSummary(
                    lapIndex: laps.count + 1,
                    startUtcEpoch: startFit.map { Int64($0) + fitEpochOffsetSeconds },
                    endUtcEpoch: tsFit.map { Int64($0) + fitEpochOffsetSeconds },
                    totalElapsedSec: elapsed,
                    totalTimerSec: timer,
                    totalDistanceM: dist,
                    avgSpeedMps: enhSpeed ?? speed,
                    avgEffortPaceMps: effortPace,
                    avgHeartRateBpm: avgHr,
                    maxHeartRateBpm: maxHr,
                    avgCadence: avgCad,
                    totalAscentM: ascent,
                    totalDescentM: descent,
                    totalCaloriesKcal: calories
                )
            )

        case 18: // session
            var tsFit: UInt32? = compressedTimestampFit
            var startFit: UInt32?
            var sportCode: UInt8?
            var subSportCode: UInt8?
            var elapsed: Double?
            var timer: Double?
            var dist: Double?
            var calories: Double?
            var ascent: Double?
            var descent: Double?
            var speed: Double?
            var enhSpeed: Double?
            var effortPace: Double?
            var avgHr: Double?
            var maxHr: Double?
            var avgCad: Double?
            var avgTemp: Double?

            for f in def.fields {
                let fPos = pos
                pos += f.size
                if f.isMalformed { continue }
                switch f.number {
                case 253:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        tsFit = v
                        lastTimestampFit = v
                    }
                case 2:
                    startFit = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian)
                case 5:
                    sportCode = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType)
                case 6:
                    subSportCode = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType)
                case 7:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        elapsed = Double(v) / 1000.0
                    }
                case 8:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        timer = Double(v) / 1000.0
                    }
                case 9:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        dist = Double(v) / 100.0
                    }
                case 11:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        calories = Double(v)
                    }
                case 14:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        speed = Double(v) / 1000.0
                    }
                case 16:
                    if let v = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType), v > 0 {
                        avgHr = Double(v)
                    }
                case 17:
                    if let v = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType), v > 0 {
                        maxHr = Double(v)
                    }
                case 18:
                    if let v = readValidUInt8(buf, at: fPos, size: f.size, baseType: f.baseType) {
                        avgCad = Double(v)
                    }
                case 22:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        ascent = Double(v)
                    }
                case 23:
                    if let v = readValidUInt16(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        descent = Double(v)
                    }
                case 57:
                    if let v = readValidInt8(buf, at: fPos, size: f.size, baseType: f.baseType) {
                        let c = Double(v)
                        if c >= -40.0 && c <= 70.0 { avgTemp = c }
                    }
                case 124:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        enhSpeed = Double(v) / 1000.0
                    }
                default:
                    break
                }
            }

            for df in def.devFields {
                let fPos = pos
                pos += df.size
                if let ep = extractEffortPace(buf: buf, at: fPos, df: df, bigEndian: def.isBigEndian, descriptors: devDescriptors) {
                    effortPace = ep
                }
            }

            let (sportName, mappedSub) = mapFitSport(sport: sportCode, subSport: subSportCode)
            session = FitSessionSummary(
                startUtcEpoch: startFit.map { Int64($0) + fitEpochOffsetSeconds },
                timestampUtcEpoch: tsFit.map { Int64($0) + fitEpochOffsetSeconds },
                rawSportCode: sportCode,
                rawSubSportCode: subSportCode,
                sportName: sportName,
                subSport: mappedSub,
                totalElapsedSec: elapsed,
                totalTimerSec: timer,
                totalDistanceM: dist,
                totalCaloriesKcal: calories,
                totalAscentM: ascent,
                totalDescentM: descent,
                avgSpeedMps: enhSpeed ?? speed,
                avgEffortPaceMps: effortPace,
                avgHeartRateBpm: avgHr,
                maxHeartRateBpm: maxHr,
                avgCadence: avgCad,
                avgTemperatureC: avgTemp
            )

        case 34: // activity
            var tsFit: UInt32? = compressedTimestampFit
            var localTsFit: UInt32?
            var totalTimer: Double?

            for f in def.fields {
                let fPos = pos
                pos += f.size
                if f.isMalformed { continue }
                switch f.number {
                case 253:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        tsFit = v
                        lastTimestampFit = v
                    }
                case 0:
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        totalTimer = Double(v) / 1000.0
                    }
                case 5:
                    localTsFit = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian)
                default:
                    break
                }
            }
            for df in def.devFields { pos += df.size }

            var tzOffsetMin: Int?
            if let u = tsFit, let l = localTsFit {
                let diffMin = Int((Int64(l) - Int64(u)) / 60)
                if diffMin >= -720 && diffMin <= 840 {
                    tzOffsetMin = diffMin
                }
            }
            activity = FitActivityHeader(
                timestampUtcEpoch: tsFit.map { Int64($0) + fitEpochOffsetSeconds },
                localTimestampFitEpoch: localTsFit.map { Int64($0) },
                inferredTzOffsetMin: tzOffsetMin,
                totalTimerSec: totalTimer
            )

        default:
            // Still track timestamp (253) if present on event or other messages for compressed timestamps
            for f in def.fields {
                let fPos = pos
                pos += f.size
                if !f.isMalformed && f.number == 253 && f.size == 4 {
                    if let v = readValidUInt32(buf, at: fPos, size: f.size, baseType: f.baseType, bigEndian: def.isBigEndian) {
                        lastTimestampFit = v
                    }
                }
            }
            for df in def.devFields {
                pos += df.size
            }
        }
    }

    // MARK: - Sport & Modality Mapping (Matching `parse_fit.py`)

    public static func mapFitSport(sport: UInt8?, subSport: UInt8?) -> (sportName: String, subSport: SportSubType) {
        switch sport {
        case 1: // running
            switch subSport {
            case 4: return ("running", .trackRun)
            case 3: return ("running", .trailRun)
            default: return ("running", .roadRun)
            }
        case 2: // cycling
            return ("cycling", .roadCycling)
        case 5: // swimming
            switch subSport {
            case nil, 0, 18: return ("swimming", .openWaterSwim)
            default: return ("swimming", .other)
            }
        case 17: // hiking
            return ("hiking", .hike)
        case 11: // walking
            return ("walking", .walk)
        case 47: // boxing
            return ("boxing", .boxing)
        default:
            return ("other", .other)
        }
    }

    // MARK: - Developer Field [16] "Effort Pace" Extraction

    private static func extractEffortPace(
        buf: UnsafeRawBufferPointer,
        at offset: Int,
        df: DevFieldDef,
        bigEndian: Bool,
        descriptors: [UInt16: DevFieldDescriptor]
    ) -> Double? {
        let key = (UInt16(df.devDataIndex) << 8) | UInt16(df.number)
        let desc = descriptors[key]
        let isEffortPace = (df.devDataIndex == 0 && df.number == 16)
            || (desc?.name.caseInsensitiveCompare("Effort Pace") == .orderedSame)
        guard isEffortPace, df.size == 4 else { return nil }

        let bits = readUInt32(buf, at: offset, bigEndian: bigEndian)
        if bits == 0xFFFF_FFFF { return nil }
        let val = Double(Float(bitPattern: bits))
        guard val.isFinite, val >= 0.0, val <= 25.0 else { return nil }
        return val
    }

    // MARK: - Primitive FIT Readers & Sentinel Filtering

    private static func baseTypeByteSize(_ baseType: UInt8) -> Int {
        switch baseType & 0x1F {
        case 0, 1, 2, 7, 10, 13: return 1
        case 3, 4, 11: return 2
        case 5, 6, 8, 12: return 4
        case 9, 14, 15, 16: return 8
        default: return 1
        }
    }

    @inline(__always)
    private static func readUInt16(_ buf: UnsafeRawBufferPointer, at offset: Int, bigEndian: Bool) -> UInt16 {
        let b0 = UInt16(buf[offset])
        let b1 = UInt16(buf[offset + 1])
        return bigEndian ? ((b0 << 8) | b1) : (b0 | (b1 << 8))
    }

    @inline(__always)
    private static func readUInt32(_ buf: UnsafeRawBufferPointer, at offset: Int, bigEndian: Bool) -> UInt32 {
        let b0 = UInt32(buf[offset])
        let b1 = UInt32(buf[offset + 1])
        let b2 = UInt32(buf[offset + 2])
        let b3 = UInt32(buf[offset + 3])
        return bigEndian
            ? ((b0 << 24) | (b1 << 16) | (b2 << 8) | b3)
            : (b0 | (b1 << 8) | (b2 << 16) | (b3 << 24))
    }

    private static func readValidUInt8(_ buf: UnsafeRawBufferPointer, at offset: Int, size: Int, baseType: UInt8) -> UInt8? {
        guard size >= 1 else { return nil }
        let v = buf[offset]
        let typeId = baseType & 0x1F
        if typeId == 10 { return v == 0x00 ? nil : v } // uint8z
        return v == 0xFF ? nil : v
    }

    private static func readValidInt8(_ buf: UnsafeRawBufferPointer, at offset: Int, size: Int, baseType: UInt8) -> Int8? {
        guard size >= 1 else { return nil }
        let v = Int8(bitPattern: buf[offset])
        return v == 0x7F ? nil : v
    }

    private static func readValidUInt16(_ buf: UnsafeRawBufferPointer, at offset: Int, size: Int, baseType: UInt8, bigEndian: Bool) -> UInt16? {
        guard size >= 2 else { return nil }
        let v = readUInt16(buf, at: offset, bigEndian: bigEndian)
        let typeId = baseType & 0x1F
        if typeId == 11 { return v == 0x0000 ? nil : v } // uint16z
        return v == 0xFFFF ? nil : v
    }

    private static func readValidUInt32(_ buf: UnsafeRawBufferPointer, at offset: Int, size: Int, baseType: UInt8, bigEndian: Bool) -> UInt32? {
        guard size >= 4 else { return nil }
        let v = readUInt32(buf, at: offset, bigEndian: bigEndian)
        let typeId = baseType & 0x1F
        if typeId == 12 { return v == 0x0000_0000 ? nil : v } // uint32z
        return v == 0xFFFF_FFFF ? nil : v
    }

    private static func readValidInt32(_ buf: UnsafeRawBufferPointer, at offset: Int, size: Int, baseType: UInt8, bigEndian: Bool) -> Int32? {
        guard size >= 4 else { return nil }
        let u = readUInt32(buf, at: offset, bigEndian: bigEndian)
        let v = Int32(bitPattern: u)
        return v == Int32.max ? nil : v
    }

    private static func readFitString(_ buf: UnsafeRawBufferPointer, at offset: Int, size: Int) -> String {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(size)
        for i in 0..<size {
            let b = buf[offset + i]
            if b == 0 { break }
            bytes.append(b)
        }
        return String(decoding: bytes, as: UTF8.self)
    }
}
