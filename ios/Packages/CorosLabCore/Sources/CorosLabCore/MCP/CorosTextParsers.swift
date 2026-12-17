import Foundation

public enum CorosTextParserError: Error, Sendable, Equatable {
    case invalidJSONEnvelope
    case missingTextContent
    case mcpToolReportedError(String)
}

public struct HRVAssessmentRecord: Codable, Sendable, Equatable {
    public let corosWakeDate: String
    public let hrvAvgReportedMs: Double?
    public let hrvEvaluation: String?
    public let hrvRangeLoMs: Double?
    public let hrvRangeHiMs: Double?
    public let hrvBaselineMs: Double?
    public let hasNoData: Bool
}

public struct ParsedSleepOverview: Sendable, Equatable {
    public let summaries: [SleepDailySummaryRecord]
    public let segments: [SleepSegmentRecord]
    public let placeholderDates: Set<String>
    public let driftWarnings: [String]
}

public struct ParsedSleepHrv: Sendable, Equatable {
    public let assessments: [HRVAssessmentRecord]
    public let samples: [IntradayHRVSample]
    public let driftWarnings: [String]
}

public struct ParsedStressSeries: Sendable, Equatable {
    public let samples: [IntradayStressSample]
    public let driftWarnings: [String]
}

public struct MCPSportRecord: Codable, Sendable, Equatable, Identifiable {
    public var id: String { workoutId }
    public let workoutId: String
    public let activityTitle: String
    public let activityDate: String
    public let sportTypeCode: Int?
    public let locationName: String?
    public let startLat: Double?
    public let startLon: Double?
    public let startUtcEpoch: Int64?
    public let endUtcEpoch: Int64?
    public let durationSec: Double?
    public let distanceM: Double?
    public let avgHrBpm: Double?
    public let caloriesKcal: Double?
    public let corosTrainingLoad: Double?
}

public struct ParsedSportRecords: Sendable, Equatable {
    public let activities: [MCPSportRecord]
    public let driftWarnings: [String]
}

public struct ParsedTrainingLoad: Sendable, Equatable {
    public let records: [TrainingLoadDailyRecord]
    public let driftWarnings: [String]
}

public struct ParsedRecoveryStatus: Sendable, Equatable {
    public let calendarDate: String
    public let recoveryPct: Double?
    public let recoveryLevel: String?
    public let estFullRecoveryHr: Double?
    public let driftWarnings: [String]
}

public struct ParsedDailyHealth: Sendable, Equatable {
    public let records: [DailyHealthRecord]
    public let sleepEnrichments: [String: SleepDailyEnrichment]
    public let driftWarnings: [String]
}

public struct SleepDailyEnrichment: Sendable, Equatable {
    public let deepMinReported: Double?
    public let lightMinReported: Double?
    public let remMinReported: Double?
    public let sleepHrAvgBpm: Double?
    public let sleepHrMinBpm: Double?
    public let sleepHrMaxBpm: Double?
}

/// Resilient line-anchored parsers for COROS MCP formatted plain-text tool payloads.
/// Mirrors `src/ingest/parse_coros_health.py` with double-JSON unwrapping, sentinel nulling,
/// legacy 1982 nap year repair, and non-fatal drift warnings on unrecognized lines.
public enum CorosTextParsers: Sendable {
    public typealias TimezoneOffsetResolver = @Sendable (_ naiveLocalEpochSec: Int64) -> Int

    /// Default timezone resolver using `America/Los_Angeles` (handles PDT/PST accurately).
    public static let defaultPacificResolver: TimezoneOffsetResolver = { naiveLocalEpochSec in
        let tz = TimeZone(identifier: "America/Los_Angeles") ?? TimeZone(secondsFromGMT: -28800)!
        let approxDate = Date(timeIntervalSince1970: Double(naiveLocalEpochSec))
        return tz.secondsFromGMT(for: approxDate) / 60
    }

    /// Builds a resolver from observed intraday stress/HRV watch timestamps (matching `LocalTimezoneResolver`).
    public static func makeObservedTimezoneResolver(
        stress: [IntradayStressSample],
        hrv: [IntradayHRVSample],
        maxGapHours: Double = 36.0
    ) -> TimezoneOffsetResolver {
        var map: [Int64: Int] = [:]
        for s in stress {
            let localNaive = s.tsUtcEpoch + Int64(s.tzOffsetMin) * 60
            map[localNaive] = s.tzOffsetMin
        }
        for h in hrv {
            let localNaive = h.tsUtcEpoch + Int64(h.tzOffsetMin) * 60
            map[localNaive] = h.tzOffsetMin
        }
        let sortedPairs = map.sorted { $0.key < $1.key }
        let keys = sortedPairs.map(\.key)
        let vals = sortedPairs.map(\.value)
        let maxGapSec = Int64(maxGapHours * 3600.0)

        return { naiveLocalEpochSec in
            if !keys.isEmpty {
                var lo = 0
                var hi = keys.count
                while lo < hi {
                    let mid = (lo + hi) / 2
                    if keys[mid] < naiveLocalEpochSec {
                        lo = mid + 1
                    } else {
                        hi = mid
                    }
                }
                var bestGap = Int64.max
                var bestTz: Int?
                if lo < keys.count {
                    let g = abs(keys[lo] - naiveLocalEpochSec)
                    if g < bestGap { bestGap = g; bestTz = vals[lo] }
                }
                if lo > 0 {
                    let g = abs(keys[lo - 1] - naiveLocalEpochSec)
                    if g < bestGap { bestGap = g; bestTz = vals[lo - 1] }
                }
                if let tz = bestTz, bestGap <= maxGapSec {
                    return tz
                }
            }
            return defaultPacificResolver(naiveLocalEpochSec)
        }
    }

    // MARK: - MCP JSON Envelope & Double-JSON Unwrapping

    /// Extracts decoded text from an MCP tool result JSON (`{"content":[{"type":"text","text":"..."}],"isError":false}`),
    /// a JSON-RPC `result` wrapper, or a raw JSON string, unwrapping COROS double-JSON encoding cleanly.
    public static func unwrapMCPEnvelopeText(_ data: Data) throws -> String {
        guard let obj = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else {
            throw CorosTextParserError.invalidJSONEnvelope
        }
        if let s = obj as? String {
            return unwrapDoubleEncodedString(s)
        }
        guard let dict = obj as? [String: Any] else {
            throw CorosTextParserError.invalidJSONEnvelope
        }
        let container: [String: Any]
        if let result = dict["result"] as? [String: Any] {
            container = result
        } else {
            container = dict
        }

        let isError = (container["isError"] as? Bool) ?? false
        guard let content = container["content"] as? [[String: Any]] else {
            throw CorosTextParserError.missingTextContent
        }
        guard let firstText = content.compactMap({ $0["text"] as? String }).first else {
            throw CorosTextParserError.missingTextContent
        }
        let unwrapped = unwrapDoubleEncodedString(firstText)
        if isError {
            throw CorosTextParserError.mcpToolReportedError(unwrapped)
        }
        return unwrapped
    }

    public static func unwrapDoubleEncodedString(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2, trimmed.hasPrefix("\""), trimmed.hasSuffix("\""),
              let data = trimmed.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(String.self, from: data)
        else {
            return text
        }
        return decoded
    }

    // MARK: - 1. Sleep Overview (`querySleepOverview`)

    public static func parseSleepOverview(
        _ rawText: String,
        source: String = "mcp_live",
        tzOffsetResolver: TimezoneOffsetResolver = defaultPacificResolver
    ) -> ParsedSleepOverview {
        let text = unwrapDoubleEncodedString(rawText)
        let lines = text.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespaces) }

        var summaries: [SleepDailySummaryRecord] = []
        var segments: [SleepSegmentRecord] = []
        var placeholderDates: Set<String> = []
        var warnings: [String] = []

        var currentWakeDate: String?
        var blockLines: [String] = []

        func flushBlock() {
            guard let wakeDate = currentWakeDate else { return }
            defer {
                currentWakeDate = nil
                blockLines = []
            }
            var sleepScore: Double?
            var dailySleepMin: Double?
            var mainSleepAsleepMin: Double?
            var mainSleepLegacyMin: Double?
            var mainSleepPeriodMin: Double?
            var napTotalMin: Double?
            var deepPct: Double?
            var lightPct: Double?
            var remPct: Double?
            var awakePct: Double?
            var awakeMin: Double?
            var awakeCount: Int?
            var isPlaceholder = false

            struct RawSeg {
                let segType: String
                let startLocal: LocalDateTime
                let endLocal: LocalDateTime
                let segAsleepMin: Double?
                let yearRepaired: Bool
            }
            var rawSegs: [RawSeg] = []

            for ln in blockLines {
                let lower = ln.lowercased()
                if lower.contains("not available yet") {
                    isPlaceholder = true
                    continue
                }
                if ln.hasPrefix("Sleep Score:") {
                    let valStr = ln.dropFirst("Sleep Score:".count).trimmingCharacters(in: .whitespaces)
                    if let raw = Double(valStr), raw.isFinite, raw > 0.0 {
                        sleepScore = raw
                    }
                    continue
                }
                if ln.hasPrefix("Daily Sleep:") {
                    dailySleepMin = parseDurationMinutes(String(ln.dropFirst("Daily Sleep:".count)))
                    continue
                }
                if ln.hasPrefix("Main Sleep (asleep):") {
                    mainSleepAsleepMin = parseDurationMinutes(String(ln.dropFirst("Main Sleep (asleep):".count)))
                    continue
                }
                if ln.hasPrefix("Main Sleep Period (incl. awake):") {
                    mainSleepPeriodMin = parseDurationMinutes(String(ln.dropFirst("Main Sleep Period (incl. awake):".count)))
                    continue
                }
                if ln.hasPrefix("Main Sleep:") {
                    mainSleepLegacyMin = parseDurationMinutes(String(ln.dropFirst("Main Sleep:".count)))
                    continue
                }
                if ln.hasPrefix("Naps Total (asleep):") {
                    napTotalMin = parseDurationMinutes(String(ln.dropFirst("Naps Total (asleep):".count)))
                    continue
                }
                if ln.hasPrefix("Naps Total:") {
                    napTotalMin = parseDurationMinutes(String(ln.dropFirst("Naps Total:".count)))
                    continue
                }
                if ln.hasPrefix("Naps Period") || ln.hasPrefix("Sleep metrics scope:") {
                    continue
                }
                if ln.hasPrefix("Deep Sleep Ratio:") {
                    deepPct = firstDouble(matching: #"([\d\.]+)\s*%"#, in: ln)
                    continue
                }
                if ln.hasPrefix("Light Sleep Ratio:") {
                    lightPct = firstDouble(matching: #"([\d\.]+)\s*%"#, in: ln)
                    continue
                }
                if ln.hasPrefix("REM Ratio:") {
                    remPct = firstDouble(matching: #"([\d\.]+)\s*%"#, in: ln)
                    continue
                }
                if ln.hasPrefix("Awake Ratio:") {
                    awakePct = firstDouble(matching: #"([\d\.]+)\s*%"#, in: ln)
                    continue
                }
                if ln.hasPrefix("Awake Time:") {
                    awakeMin = parseDurationMinutes(String(ln.dropFirst("Awake Time:".count)))
                    continue
                }
                if ln.hasPrefix("Awake Count") {
                    if let v = firstDouble(matching: #":\s*(\d+)"#, in: ln) {
                        awakeCount = Int(v)
                    }
                    continue
                }
                if ln.hasPrefix("Main Sleep Window:") || ln.hasPrefix("Main Sleep Segment:") || ln.hasPrefix("Nap Window:") {
                    let segType = ln.hasPrefix("Nap Window:") ? "nap" : "main"
                    var segAsleep: Double?
                    if ln.hasPrefix("Main Sleep Segment:") {
                        let afterColon = ln.dropFirst("Main Sleep Segment:".count)
                        let prefix = afterColon.split(separator: ",", maxSplits: 1).first.map(String.init) ?? ""
                        segAsleep = parseDurationMinutes(prefix)
                    }
                    if let (sRaw, eRaw) = parseWindowPair(ln) {
                        let wakeYear = Int(wakeDate.prefix(4)) ?? sRaw.year
                        var sDt = sRaw
                        var eDt = eRaw
                        var repaired = false
                        if sDt.year < 2020 || eDt.year < 2020
                            || abs(sDt.year - wakeYear) > 1 || abs(eDt.year - wakeYear) > 1
                        {
                            sDt = LocalDateTime(year: wakeYear, month: sDt.month, day: sDt.day, hour: sDt.hour, minute: sDt.minute)
                            eDt = LocalDateTime(year: wakeYear, month: eDt.month, day: eDt.day, hour: eDt.hour, minute: eDt.minute)
                            if eDt.naiveEpochSec < sDt.naiveEpochSec {
                                eDt = eDt.addingDays(1)
                            }
                            repaired = true
                        }
                        rawSegs.append(RawSeg(segType: segType, startLocal: sDt, endLocal: eDt, segAsleepMin: segAsleep, yearRepaired: repaired))
                    } else {
                        warnings.append("Unparseable sleep window for \(wakeDate): \(ln)")
                    }
                    continue
                }

                warnings.append("Unrecognized sleep overview line (\(wakeDate)): \(ln)")
            }

            if isPlaceholder {
                placeholderDates.insert(wakeDate)
            }

            let mains = rawSegs.filter { $0.segType == "main" }.sorted { $0.startLocal.naiveEpochSec < $1.startLocal.naiveEpochSec }
            let naps = rawSegs.filter { $0.segType == "nap" }.sorted { $0.startLocal.naiveEpochSec < $1.startLocal.naiveEpochSec }

            var resolvedMainAsleep = mainSleepAsleepMin
            if resolvedMainAsleep == nil, let leg = mainSleepLegacyMin {
                if !mains.isEmpty {
                    resolvedMainAsleep = leg
                } else if dailySleepMin == nil {
                    dailySleepMin = leg
                }
            }
            if dailySleepMin == nil {
                if let ma = resolvedMainAsleep {
                    dailySleepMin = ma + (napTotalMin ?? 0.0)
                } else if let nt = napTotalMin, !naps.isEmpty {
                    dailySleepMin = nt
                }
            }

            var mainPeriodSum = 0.0
            for (segType, list) in [("main", mains), ("nap", naps)] {
                for (i, seg) in list.enumerated() {
                    let idx = i + 1
                    let bioDate = computeBioDate(seg.startLocal)
                    let startNaive = seg.startLocal.naiveEpochSec
                    let endNaive = seg.endLocal.naiveEpochSec
                    let startTz = tzOffsetResolver(startNaive)
                    let endTz = tzOffsetResolver(endNaive)
                    let startUtc = startNaive - Int64(startTz) * 60
                    let endUtc = endNaive - Int64(endTz) * 60
                    let periodMin = (Double(endUtc - startUtc) / 60.0 * 100.0).rounded() / 100.0
                    if segType == "main" {
                        mainPeriodSum += periodMin
                    }

                    var segAsleep = seg.segAsleepMin
                    if segAsleep == nil {
                        if segType == "main", mains.count == 1 {
                            segAsleep = resolvedMainAsleep
                        } else if segType == "nap", naps.count == 1 {
                            segAsleep = napTotalMin
                        }
                    }

                    segments.append(
                        SleepSegmentRecord(
                            segmentId: "\(bioDate)_\(segType)_\(idx)",
                            bioDate: bioDate,
                            corosWakeDate: wakeDate,
                            segmentType: segType,
                            segmentIndex: idx,
                            startUtcEpoch: startUtc,
                            endUtcEpoch: endUtc,
                            tzOffsetMin: startTz,
                            durationPeriodMin: periodMin,
                            durationAsleepMin: segAsleep,
                            yearRepaired: seg.yearRepaired,
                            source: source
                        )
                    )
                }
            }

            if mainSleepPeriodMin == nil, !mains.isEmpty {
                mainSleepPeriodMin = (mainPeriodSum * 100.0).rounded() / 100.0
            }

            summaries.append(
                SleepDailySummaryRecord(
                    bioDate: wakeDate,
                    corosWakeDate: wakeDate,
                    sleepScore: sleepScore,
                    dailySleepMin: dailySleepMin,
                    mainSleepAsleepMin: resolvedMainAsleep,
                    mainSleepPeriodMin: mainSleepPeriodMin,
                    napTotalMin: napTotalMin,
                    deepPct: deepPct,
                    lightPct: lightPct,
                    remPct: remPct,
                    awakePct: awakePct,
                    awakeMin: awakeMin,
                    awakeCount: awakeCount,
                    isSplitMainSleep: mains.count > 1,
                    mainSegmentCount: mains.count,
                    napSegmentCount: naps.count,
                    source: source
                )
            )
        }

        for ln in lines where !ln.isEmpty {
            if isISODateLine(ln) {
                flushBlock()
                currentWakeDate = ln
                continue
            }
            if currentWakeDate == nil {
                // Header / separator / note lines before the first date block
                if ln.hasPrefix("Sleep") || ln.hasPrefix("===") || ln.hasPrefix("---") || ln.hasPrefix("Note:") {
                    continue
                }
                warnings.append("Unrecognized sleep overview header line: \(ln)")
                continue
            }
            blockLines.append(ln)
        }
        flushBlock()

        return ParsedSleepOverview(
            summaries: summaries,
            segments: segments,
            placeholderDates: placeholderDates,
            driftWarnings: warnings
        )
    }

    // MARK: - 2. Sleep HRV (`querySleepHrv`)

    public static func parseSleepHrv(_ rawText: String, source: String = "mcp_live") -> ParsedSleepHrv {
        let text = unwrapDoubleEncodedString(rawText)
        let lines = text.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespaces) }

        enum Section { case none, assessment, timeseries }
        var section: Section = .none
        var currentDate: String?
        var avgMs: Double?
        var evaluation: String?
        var loMs: Double?
        var hiMs: Double?
        var baseMs: Double?
        var noData = false

        var assessments: [HRVAssessmentRecord] = []
        var samples: [IntradayHRVSample] = []
        var warnings: [String] = []

        func flushAssessment() {
            guard section == .assessment, let d = currentDate else { return }
            if avgMs != nil || loMs != nil || baseMs != nil || noData {
                assessments.append(
                    HRVAssessmentRecord(
                        corosWakeDate: d,
                        hrvAvgReportedMs: avgMs,
                        hrvEvaluation: evaluation,
                        hrvRangeLoMs: loMs,
                        hrvRangeHiMs: hiMs,
                        hrvBaselineMs: baseMs,
                        hasNoData: noData
                    )
                )
            }
            avgMs = nil; evaluation = nil; loMs = nil; hiMs = nil; baseMs = nil; noData = false
        }

        for ln in lines where !ln.isEmpty {
            if ln.hasPrefix("Sleep HRV —") || ln.hasPrefix("Sleep HRV -") || ln.hasPrefix("HRV —") || ln.hasPrefix("HRV -") || ln.hasPrefix("===") || ln.hasPrefix("---") || ln.hasPrefix("Note:") {
                continue
            }
            if ln.hasPrefix("HRV Assessment") {
                flushAssessment()
                section = .assessment
                currentDate = nil
                continue
            }
            if ln.hasPrefix("Sleep HRV Time Series") {
                flushAssessment()
                section = .timeseries
                currentDate = nil
                continue
            }
            if let datePrefix = matchDateColonPrefix(ln) {
                if section == .assessment { flushAssessment() }
                currentDate = datePrefix
                continue
            }

            if section == .assessment, currentDate != nil {
                if ln.caseInsensitiveCompare("No data") == .orderedSame {
                    noData = true
                    continue
                }
                if let groups = regexCaptures(#"^HRV Avg:\s*([\d\.]+)\s*ms\s*[—\-]\s*(.+)$"#, in: ln), groups.count == 2 {
                    avgMs = Double(groups[0])
                    evaluation = groups[1].trimmingCharacters(in: .whitespaces)
                    continue
                }
                if let groups = regexCaptures(#"^Normal Range:\s*([\d\.]+)\s*-\s*([\d\.]+)\s*ms$"#, in: ln), groups.count == 2 {
                    loMs = Double(groups[0])
                    hiMs = Double(groups[1])
                    continue
                }
                if let groups = regexCaptures(#"^Baseline:\s*([\d\.]+)\s*ms$"#, in: ln), groups.count == 1 {
                    baseMs = Double(groups[0])
                    continue
                }
                warnings.append("Unrecognized HRV assessment line: \(ln)")
                continue
            }

            if ln.hasPrefix("timestamp=") {
                if let g = regexCaptures(
                    #"^timestamp=(\d+),\s*timezone=(-?\d+),\s*hrv=([\d\.]+)\s*ms,\s*status=(-?\d+),\s*confidence=([\d\.]+)$"#,
                    in: ln
                ), g.count == 5,
                   let ts = Int64(g[0]),
                   let rawTz = Int(g[1]),
                   let hrv = Double(g[2]), hrv.isFinite,
                   let status = Int(g[3]),
                   let conf = Double(g[4]), conf.isFinite
                {
                    samples.append(
                        IntradayHRVSample(
                            tsUtcEpoch: ts,
                            tzOffsetMin: rawTz * 15,
                            corosWakeDate: currentDate,
                            hrvMs: hrv,
                            status: status,
                            confidence: conf,
                            source: source
                        )
                    )
                } else {
                    warnings.append("Unparseable HRV point: \(ln)")
                }
                continue
            }

            warnings.append("Unrecognized HRV line: \(ln)")
        }
        flushAssessment()

        return ParsedSleepHrv(assessments: assessments, samples: samples, driftWarnings: warnings)
    }

    // MARK: - 3. Intraday Stress (`queryStressTimeSeries`)

    public static func parseStressTimeSeries(_ rawText: String, source: String = "mcp_live") -> ParsedStressSeries {
        let text = unwrapDoubleEncodedString(rawText)
        let lines = text.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespaces) }

        var samples: [IntradayStressSample] = []
        var warnings: [String] = []

        for ln in lines where !ln.isEmpty {
            if ln.hasPrefix("Stress") || ln.hasPrefix("===") || ln.hasPrefix("---") || ln.hasPrefix("Note:") {
                continue
            }
            if matchDateColonPrefix(ln) != nil {
                continue
            }
            if ln.hasPrefix("timestamp=") {
                if let g = regexCaptures(
                    #"^timestamp=(\d+),\s*timezone=(-?\d+),\s*stress=([\d\.]+),\s*score=(-?\d+),\s*stressHrv=([\d\.]+),\s*stressHr=([\d\.]+)$"#,
                    in: ln
                ), g.count == 6,
                   let ts = Int64(g[0]),
                   let rawTz = Int(g[1]),
                   let stress = Double(g[2]), stress.isFinite,
                   let score = Int(g[3]),
                   let sHrv = Double(g[4]), sHrv.isFinite,
                   let sHr = Double(g[5]), sHr.isFinite
                {
                    samples.append(
                        IntradayStressSample(
                            tsUtcEpoch: ts,
                            tzOffsetMin: rawTz * 15,
                            stress: stress,
                            score: score,
                            stressHrv: sHrv,
                            stressHr: sHr,
                            source: source
                        )
                    )
                } else {
                    warnings.append("Unparseable stress point: \(ln)")
                }
                continue
            }
            warnings.append("Unrecognized stress line: \(ln)")
        }

        return ParsedStressSeries(samples: samples, driftWarnings: warnings)
    }

    // MARK: - 4. Sport Records (`querySportRecords`)

    public static func parseSportRecords(_ rawText: String) -> ParsedSportRecords {
        let text = unwrapDoubleEncodedString(rawText)
        let lines = text.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespaces) }

        var activities: [MCPSportRecord] = []
        var warnings: [String] = []

        var curTitle: String?
        var curDate: String?
        var curLines: [String] = []

        func flushActivity() {
            guard let title = curTitle, let actDate = curDate else { return }
            defer {
                curTitle = nil
                curDate = nil
                curLines = []
            }
            let block = curLines.joined(separator: "\n")
            guard let labelGroups = regexCaptures(#"LabelId:\s*(\d+)"#, in: block),
                  let workoutId = labelGroups.first
            else {
                warnings.append("Activity block missing LabelId: \(title) (\(actDate))")
                return
            }

            let sportTypeCode = regexCaptures(#"SportType:\s*(\d+)"#, in: block).flatMap { Int($0[0]) }
            let location = curLines.first(where: { $0.hasPrefix("Location:") })
                .map { String($0.dropFirst("Location:".count)).trimmingCharacters(in: .whitespaces) }

            var startLat: Double?
            var startLon: Double?
            if let cg = regexCaptures(#"Start Coordinates:\s*(-?[\d\.]+),\s*(-?[\d\.]+)"#, in: block), cg.count == 2 {
                startLat = Double(cg[0]).finiteOrNil
                startLon = Double(cg[1]).finiteOrNil
            }

            var startUtc: Int64?
            var endUtc: Int64?
            if let tw = regexCaptures(#"startTimestamp=(\d+)\s*\|\s*endTimestamp=(\d+)"#, in: block), tw.count == 2 {
                startUtc = Int64(tw[0])
                endUtc = Int64(tw[1])
            }

            let durationSec = regexCaptures(#"Duration:\s*(\d+:\d+(?::\d+)?)"#, in: block).flatMap { parseHMSSec($0[0]) }

            var distanceM: Double?
            if let dg = regexCaptures(#"Distance:\s*([\d\.]+)\s*(km|m)\b"#, in: block), dg.count == 2, let v = Double(dg[0]) {
                distanceM = dg[1] == "km" ? v * 1000.0 : v
            }

            let avgHr = firstDouble(matching: #"Avg HR:\s*([\d\.]+)\s*bpm"#, in: block)
            let calories = firstDouble(matching: #"Calories:\s*([\d\.]+)\s*kcal"#, in: block)
            let trainingLoad = firstDouble(matching: #"Training Load:\s*([\d\.]+)"#, in: block)

            activities.append(
                MCPSportRecord(
                    workoutId: workoutId,
                    activityTitle: title,
                    activityDate: actDate,
                    sportTypeCode: sportTypeCode,
                    locationName: location,
                    startLat: startLat,
                    startLon: startLon,
                    startUtcEpoch: startUtc,
                    endUtcEpoch: endUtc,
                    durationSec: durationSec,
                    distanceM: distanceM,
                    avgHrBpm: avgHr,
                    caloriesKcal: calories,
                    corosTrainingLoad: trainingLoad
                )
            )
        }

        for ln in lines where !ln.isEmpty {
            if let hdr = regexCaptures(#"^\d+\.\s+(.+?)\s+[—\-]\s+(\d{4}-\d{2}-\d{2})$"#, in: ln), hdr.count == 2 {
                flushActivity()
                curTitle = hdr[0].trimmingCharacters(in: .whitespaces)
                curDate = hdr[1]
                continue
            }
            if curTitle == nil {
                if ln.hasPrefix("Sport Records") || ln.hasPrefix("Activities") || ln.hasPrefix("Workouts")
                    || ln.hasPrefix("Total") || ln.hasPrefix("No ") || ln.hasPrefix("===") || ln.hasPrefix("---") || ln.hasPrefix("Note:")
                {
                    continue
                }
                warnings.append("Unrecognized sport records header line: \(ln)")
                continue
            }
            curLines.append(ln)
        }
        flushActivity()

        return ParsedSportRecords(activities: activities, driftWarnings: warnings)
    }

    // MARK: - 5. Training Load, Recovery & Daily Health

    public static func parseTrainingLoad(_ rawText: String, source: String = "mcp_live") -> ParsedTrainingLoad {
        let text = unwrapDoubleEncodedString(rawText)
        let lines = text.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespaces) }

        var records: [TrainingLoadDailyRecord] = []
        var warnings: [String] = []
        var curDate: String?
        var comment: String?
        var stl: Double?
        var ltl: Double?
        var ratio: Double?

        func flush() {
            guard let d = curDate else { return }
            records.append(
                TrainingLoadDailyRecord(
                    calendarDate: d,
                    comment: comment,
                    shortTermLoad: stl,
                    longTermLoad: ltl,
                    loadRatio: ratio,
                    source: source
                )
            )
            curDate = nil; comment = nil; stl = nil; ltl = nil; ratio = nil
        }

        for ln in lines where !ln.isEmpty {
            if isISODateLine(ln) {
                flush()
                curDate = ln
                continue
            }
            if curDate == nil {
                if ln.hasPrefix("Training Load") || ln.hasPrefix("EvoLab") || ln.hasPrefix("===") || ln.hasPrefix("---") || ln.hasPrefix("Note:") {
                    continue
                }
                warnings.append("Unrecognized training load header line: \(ln)")
                continue
            }
            if ln.hasPrefix("Comment:") {
                comment = String(ln.dropFirst("Comment:".count)).trimmingCharacters(in: .whitespaces)
            } else if ln.hasPrefix("Short-Term Load:") {
                stl = Double(ln.dropFirst("Short-Term Load:".count).trimmingCharacters(in: .whitespaces))
            } else if ln.hasPrefix("Long-Term Load:") {
                ltl = Double(ln.dropFirst("Long-Term Load:".count).trimmingCharacters(in: .whitespaces))
            } else if ln.hasPrefix("Load Ratio:") {
                ratio = Double(ln.dropFirst("Load Ratio:".count).trimmingCharacters(in: .whitespaces))
            } else {
                warnings.append("Unrecognized training load line (\(curDate ?? "")): \(ln)")
            }
        }
        flush()
        return ParsedTrainingLoad(records: records, driftWarnings: warnings)
    }

    public static func parseRecoveryStatus(_ rawText: String, calendarDate: String) -> ParsedRecoveryStatus {
        let text = unwrapDoubleEncodedString(rawText)
        let lines = text.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespaces) }

        var pct: Double?
        var level: String?
        var estHr: Double?
        var warnings: [String] = []

        for ln in lines where !ln.isEmpty {
            if ln.hasPrefix("Recovery Status") || ln.hasPrefix("EvoLab") || ln.hasPrefix("===") || ln.hasPrefix("---") || ln.hasPrefix("Note:") {
                continue
            }
            if let v = firstDouble(matching: #"^Recovery:\s*([\d\.]+)\s*%$"#, in: ln) {
                pct = v
            } else if let g = regexCaptures(#"^Level:\s*(.+)$"#, in: ln), g.count == 1 {
                level = g[0].trimmingCharacters(in: .whitespaces)
            } else if let v = firstDouble(matching: #"^Estimated Full Recovery:\s*([\d\.]+)\s*h$"#, in: ln) {
                estHr = v
            } else {
                warnings.append("Unrecognized recovery line: \(ln)")
            }
        }
        return ParsedRecoveryStatus(
            calendarDate: calendarDate,
            recoveryPct: pct,
            recoveryLevel: level,
            estFullRecoveryHr: estHr,
            driftWarnings: warnings
        )
    }

    public static func parseDailyHealthData(_ rawText: String, source: String = "mcp_live") -> ParsedDailyHealth {
        let text = unwrapDoubleEncodedString(rawText)
        let lines = text.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespaces) }

        var records: [DailyHealthRecord] = []
        var enrichments: [String: SleepDailyEnrichment] = [:]
        var warnings: [String] = []

        var curDate: String?
        var steps: Int?
        var calories: Double?
        var exerciseMin: Double?
        var avgStress: Double?
        var sleepHrAvg: Double?
        var sleepHrMin: Double?
        var sleepHrMax: Double?
        var deepMin: Double?
        var lightMin: Double?
        var remMin: Double?

        func flush() {
            guard let d = curDate else { return }
            records.append(
                DailyHealthRecord(
                    calendarDate: d,
                    steps: steps,
                    caloriesKcal: calories,
                    exerciseMin: exerciseMin,
                    avgStress: avgStress,
                    sleepHrAvgBpm: sleepHrAvg,
                    sleepHrMinBpm: sleepHrMin,
                    sleepHrMaxBpm: sleepHrMax,
                    source: source
                )
            )
            if deepMin != nil || lightMin != nil || remMin != nil || sleepHrAvg != nil {
                enrichments[d] = SleepDailyEnrichment(
                    deepMinReported: deepMin,
                    lightMinReported: lightMin,
                    remMinReported: remMin,
                    sleepHrAvgBpm: sleepHrAvg,
                    sleepHrMinBpm: sleepHrMin,
                    sleepHrMaxBpm: sleepHrMax
                )
            }
            curDate = nil; steps = nil; calories = nil; exerciseMin = nil; avgStress = nil
            sleepHrAvg = nil; sleepHrMin = nil; sleepHrMax = nil
            deepMin = nil; lightMin = nil; remMin = nil
        }

        for ln in lines where !ln.isEmpty {
            if let g = regexCaptures(#"^---\s*(\d{4})(\d{2})(\d{2})\s*---$"#, in: ln), g.count == 3 {
                flush()
                curDate = "\(g[0])-\(g[1])-\(g[2])"
                continue
            }
            guard curDate != nil else {
                if ln.hasPrefix("Daily Health") || ln.hasPrefix("===") || ln.hasPrefix("---") || ln.hasPrefix("Note:") {
                    continue
                }
                warnings.append("Unrecognized daily health header line: \(ln)")
                continue
            }
            if ln.hasPrefix("Steps:") {
                if let g = regexCaptures(#"Steps:\s*([\d,]+)"#, in: ln) {
                    steps = Int(g[0].replacingOccurrences(of: ",", with: ""))
                }
                if let g = regexCaptures(#"Calories:\s*([\d,\.]+)\s*kcal"#, in: ln) {
                    calories = Double(g[0].replacingOccurrences(of: ",", with: ""))
                }
                if let g = regexCaptures(#"Exercise:\s*([^|]+)$"#, in: ln) {
                    exerciseMin = parseDurationMinutes(g[0])
                }
            } else if let v = firstDouble(matching: #"^Stress:\s*Avg\s*([\d\.]+)$"#, in: ln) {
                avgStress = v
            } else if ln.hasPrefix("Sleep Summary:") {
                continue
            } else if ln.hasPrefix("Sleep HR:") {
                sleepHrAvg = firstDouble(matching: #"Avg\s*([\d\.]+)\s*bpm"#, in: ln)
                sleepHrMin = firstDouble(matching: #"Min\s*([\d\.]+)\s*bpm"#, in: ln)
                sleepHrMax = firstDouble(matching: #"Max\s*([\d\.]+)\s*bpm"#, in: ln)
            } else if ln.contains("Deep:") || ln.contains("Light:") || ln.contains("REM:") {
                for part in ln.split(separator: "|") {
                    let p = part.trimmingCharacters(in: .whitespaces)
                    if p.hasPrefix("Deep:") { deepMin = parseDurationMinutes(String(p.dropFirst(5))) }
                    else if p.hasPrefix("Light:") { lightMin = parseDurationMinutes(String(p.dropFirst(6))) }
                    else if p.hasPrefix("REM:") { remMin = parseDurationMinutes(String(p.dropFirst(4))) }
                }
            } else {
                warnings.append("Unrecognized daily health line (\(curDate ?? "")): \(ln)")
            }
        }
        flush()
        return ParsedDailyHealth(records: records, sleepEnrichments: enrichments, driftWarnings: warnings)
    }

    // MARK: - Helpers

    public static func parseDurationMinutes(_ text: String) -> Double? {
        let s = text.trimmingCharacters(in: .whitespaces)
        if let g = regexCaptures(#"(\d+)\s*h(?:\s*(\d+)\s*min)?"#, in: s) {
            let hrs = Int(g[0]) ?? 0
            let mins = g.count > 1 ? (Int(g[1]) ?? 0) : 0
            return Double(hrs * 60 + mins)
        }
        if let g = regexCaptures(#"(\d+)\s*min"#, in: s), let m = Int(g[0]) {
            return Double(m)
        }
        return nil
    }

    public static func parseHMSSec(_ text: String) -> Double? {
        let parts = text.trimmingCharacters(in: .whitespaces).split(separator: ":").compactMap { Int($0) }
        if parts.count == 3 {
            return Double(parts[0] * 3600 + parts[1] * 60 + parts[2])
        }
        if parts.count == 2 {
            return Double(parts[0] * 60 + parts[1])
        }
        return nil
    }

    private struct LocalDateTime {
        let year: Int
        let month: Int
        let day: Int
        let hour: Int
        let minute: Int

        var naiveEpochSec: Int64 {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = TimeZone(secondsFromGMT: 0)!
            var comps = DateComponents()
            comps.year = year
            comps.month = month
            comps.day = day
            comps.hour = hour
            comps.minute = minute
            comps.second = 0
            let dt = cal.date(from: comps) ?? Date(timeIntervalSince1970: 0)
            return Int64(dt.timeIntervalSince1970.rounded())
        }

        var isoDate: String {
            String(format: "%04d-%02d-%02d", year, month, day)
        }

        func addingDays(_ days: Int) -> LocalDateTime {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = TimeZone(secondsFromGMT: 0)!
            let dt = Date(timeIntervalSince1970: Double(naiveEpochSec))
            let next = cal.date(byAdding: .day, value: days, to: dt) ?? dt
            let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: next)
            return LocalDateTime(
                year: c.year ?? year,
                month: c.month ?? month,
                day: c.day ?? day,
                hour: c.hour ?? hour,
                minute: c.minute ?? minute
            )
        }
    }

    private static func computeBioDate(_ localStart: LocalDateTime) -> String {
        if localStart.hour >= 16 {
            return localStart.addingDays(1).isoDate
        }
        return localStart.isoDate
    }

    private static func parseWindowPair(_ line: String) -> (LocalDateTime, LocalDateTime)? {
        guard let g = regexCaptures(
            #"(\d{4})-(\d{2})-(\d{2})\s+(\d{2}):(\d{2})\s*-\s*(\d{4})-(\d{2})-(\d{2})\s+(\d{2}):(\d{2})"#,
            in: line
        ), g.count == 10,
              let y1 = Int(g[0]), let m1 = Int(g[1]), let d1 = Int(g[2]), let h1 = Int(g[3]), let mi1 = Int(g[4]),
              let y2 = Int(g[5]), let m2 = Int(g[6]), let d2 = Int(g[7]), let h2 = Int(g[8]), let mi2 = Int(g[9])
        else {
            return nil
        }
        return (
            LocalDateTime(year: y1, month: m1, day: d1, hour: h1, minute: mi1),
            LocalDateTime(year: y2, month: m2, day: d2, hour: h2, minute: mi2)
        )
    }

    private static func isISODateLine(_ s: String) -> Bool {
        guard s.count == 10 else { return false }
        return regexCaptures(#"^(\d{4}-\d{2}-\d{2})$"#, in: s) != nil
    }

    private static func matchDateColonPrefix(_ s: String) -> String? {
        regexCaptures(#"^(\d{4}-\d{2}-\d{2}):"#, in: s)?.first
    }

    private static func firstDouble(matching pattern: String, in text: String) -> Double? {
        guard let g = regexCaptures(pattern, in: text), let first = g.first else { return nil }
        return Double(first).finiteOrNil
    }

    private static func regexCaptures(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range) else { return nil }
        var out: [String] = []
        for idx in 1..<match.numberOfRanges {
            let r = match.range(at: idx)
            if r.location != NSNotFound, let sr = Range(r, in: text) {
                out.append(String(text[sr]))
            }
        }
        return out
    }
}
