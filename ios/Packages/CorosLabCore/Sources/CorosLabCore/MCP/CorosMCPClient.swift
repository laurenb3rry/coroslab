import Foundation

public enum CorosMCPError: Error, LocalizedError, Sendable, Equatable {
    case invalidEndpointURL
    case httpStatusError(Int, String)
    case jsonRPCError(code: Int, message: String)
    case malformedResponse(String)
    case fitDailyQuotaExceeded(date: String, limit: Int)
    case fitDownloadMissingPayload(workoutId: String)
    case retryExhausted(lastStatus: Int)

    public var errorDescription: String? {
        switch self {
        case .invalidEndpointURL:
            return "Invalid COROS MCP endpoint URL."
        case .httpStatusError(let status, let detail):
            let trimmed = detail.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                return "COROS MCP HTTP \(status)."
            }
            return "COROS MCP HTTP \(status): \(String(trimmed.prefix(180)))"
        case .jsonRPCError(let code, let message):
            return "COROS MCP RPC \(code): \(message)"
        case .malformedResponse(let detail):
            return "COROS MCP malformed response: \(detail)"
        case .fitDailyQuotaExceeded(let date, let limit):
            return "Daily .FIT quota reached (\(limit)/\(limit)) for \(date)."
        case .fitDownloadMissingPayload(let wid):
            return "COROS MCP returned empty .FIT payload for workout \(wid)."
        case .retryExhausted(let status):
            return "COROS MCP unavailable after retries (HTTP \(status))."
        }
    }
}

public struct MCPFitDownloadResult: Sendable, Equatable {
    public let workoutId: String
    public let fitBytes: Data
    public let wasSkippedAlreadyPersisted: Bool

    public init(workoutId: String, fitBytes: Data, wasSkippedAlreadyPersisted: Bool = false) {
        self.workoutId = workoutId
        self.fitBytes = fitBytes
        self.wasSkippedAlreadyPersisted = wasSkippedAlreadyPersisted
    }
}

/// Streamable HTTP MCP JSON-RPC 2.0 client for COROS (`https://mcpus.coros.com/mcp`).
///
/// Features:
/// - `Accept: application/json, text/event-stream` with both JSON and SSE `data:` frame decoding
/// - `Mcp-Session-Id` handshake capture & forwarding
/// - Bounded exponential backoff on HTTP 429 / 5xx
/// - Strict local `<= 50/day` `.FIT` quota enforcement + `hasWorkout(id:)` pre-flight skip
/// - Automatic `<= 7d` date chunking for HRV, stress, and sleep overview queries
public actor CorosMCPClient {
    private let tokenManager: OAuthTokenManager
    private let repository: CorosRepository
    private let transport: any HTTPTransport
    private let fallbackEndpointURL: URL
    private let maxRetries: Int
    private let baseBackoffNanoseconds: UInt64
    private let todayISOProvider: @Sendable () -> String

    private var sessionId: String?
    private var negotiatedProtocolVersion: String = "2025-03-26"
    private var isSessionInitialized: Bool = false
    private var discoveredToolNames: [String]? = nil
    private var nextRequestId: Int = 1

    public init(
        tokenManager: OAuthTokenManager,
        repository: CorosRepository,
        transport: any HTTPTransport = URLSessionHTTPTransport(),
        fallbackEndpointURL: URL = URL(string: "https://mcpus.coros.com/mcp")!,
        maxRetries: Int = 3,
        baseBackoffNanoseconds: UInt64 = 500_000_000,
        todayISOProvider: @escaping @Sendable () -> String = { CorosMCPClient.utcTodayISO() }
    ) {
        self.tokenManager = tokenManager
        self.repository = repository
        self.transport = transport
        self.fallbackEndpointURL = fallbackEndpointURL
        self.maxRetries = maxRetries
        self.baseBackoffNanoseconds = baseBackoffNanoseconds
        self.todayISOProvider = todayISOProvider
    }

    public static func utcTodayISO() -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let c = cal.dateComponents([.year, .month, .day], from: Date())
        return String(format: "%04d-%02d-%02d", c.year ?? 1970, c.month ?? 1, c.day ?? 1)
    }

    // MARK: - MCP Session & JSON-RPC Transport

    public func initializeSessionIfNeeded() async throws {
        if isSessionInitialized { return }
        let initData = try await callJSONRPC(
            method: "initialize",
            params: [
                "protocolVersion": "2025-03-26",
                "capabilities": [:],
                "clientInfo": ["name": "coros-ios", "version": "1.0.0"],
            ],
            isInitialize: true
        )
        if let obj = try? JSONSerialization.jsonObject(with: initData) as? [String: Any],
           let res = obj["result"] as? [String: Any],
           let pv = res["protocolVersion"] as? String, !pv.isEmpty
        {
            negotiatedProtocolVersion = pv
        }
        // Complete MCP Streamable HTTP handshake (required by Spring AI MCP before tools/call)
        try await sendNotification(method: "notifications/initialized")
        isSessionInitialized = true
    }

    public func listAvailableTools() async throws -> [String] {
        try await initializeSessionIfNeeded()
        let raw = try await callJSONRPC(method: "tools/list", params: [:], isInitialize: false)
        guard let obj = try? JSONSerialization.jsonObject(with: raw) as? [String: Any],
              let result = obj["result"] as? [String: Any],
              let tools = result["tools"] as? [[String: Any]]
        else {
            return []
        }
        let names = tools.compactMap { $0["name"] as? String }
        discoveredToolNames = names
        return names
    }

    /// Returns true if COROS's live `tools/list` exposes a tool matching `requested`.
    /// Used to cleanly skip optional/deprecated endpoints (like `queryRecoveryStatus` on Build2.11.15)
    /// without firing failing RPC calls or surfacing spurious sync warnings.
    public func hasLiveTool(matching requested: String) async -> Bool {
        if let cached = discoveredToolNames {
            return resolveLiveToolName(for: requested, available: cached) != nil
        }
        guard let live = try? await listAvailableTools(), !live.isEmpty else {
            return false
        }
        return resolveLiveToolName(for: requested, available: live) != nil
    }

    private func resolveLiveToolName(for requested: String, available: [String]) -> String? {
        if available.contains(requested) { return requested }
        // 1. Case-insensitive / separator-insensitive exact match (camelCase <-> snake_case)
        let normReq = Self.normalizeToolKey(requested)
        if let exactNorm = available.first(where: { Self.normalizeToolKey($0) == normReq }) {
            return exactNorm
        }
        // 2. Suffix match (e.g., namespace prefix like "coros_querySleepHrv" or "mcp__coros__querySleepHrv")
        if let suffixMatch = available.first(where: { Self.normalizeToolKey($0).hasSuffix(normReq) }) {
            return suffixMatch
        }
        // 3. Semantic keyword fallback per tool family
        let keywords: [String: [[String]]] = [
            "queryStressTimeSeries": [["stress", "series"], ["stress", "time"], ["intraday", "stress"]],
            "querySleepHrv": [["sleep", "hrv"], ["hrv", "sleep"], ["overnight", "hrv"]],
            "querySleepOverview": [["sleep", "overview"], ["sleep", "summary"], ["sleep", "data"], ["sleep"]],
            "queryTrainingLoadAssessment": [["training", "load"], ["load", "assessment"], ["evolab"]],
            "queryRecoveryStatus": [["recovery", "status"], ["recovery"]],
            "querySportRecords": [["sport", "record"], ["activit", "list"], ["activit", "record"], ["workout", "list"]],
            "downloadActivityFitFiles": [["download", "fit"], ["fit", "file"]],
            "queryActivityFitFileDownloadUrls": [["fit", "url"], ["download", "url"]],
            "queryDailyHealthData": [["daily", "health"]],
        ]
        if let groups = keywords[requested] {
            for group in groups {
                if let match = available.first(where: { candidate in
                    let low = candidate.lowercased()
                    return group.allSatisfy { low.contains($0) }
                }) {
                    return match
                }
            }
        }
        return nil
    }

    private static func normalizeToolKey(_ s: String) -> String {
        s.lowercased().filter { $0.isLetter || $0.isNumber }
    }

    public func callToolRaw(name: String, arguments: [String: Any]) async throws -> Data {
        try await initializeSessionIfNeeded()
        let effectiveName: String
        if let cached = discoveredToolNames, let resolved = resolveLiveToolName(for: name, available: cached) {
            effectiveName = resolved
        } else {
            effectiveName = name
        }

        do {
            return try await callJSONRPC(
                method: "tools/call",
                params: [
                    "name": effectiveName,
                    "arguments": arguments,
                ],
                isInitialize: false
            )
        } catch CorosMCPError.httpStatusError(let code, _) where code == 404 || code == 400 {
            // Re-establish session once if server evicted Mcp-Session-Id
            sessionId = nil
            isSessionInitialized = false
            try await initializeSessionIfNeeded()
            return try await callJSONRPC(
                method: "tools/call",
                params: [
                    "name": effectiveName,
                    "arguments": arguments,
                ],
                isInitialize: false
            )
        } catch CorosMCPError.jsonRPCError(let code, let message) where code == -32602 || message.lowercased().contains("unknown tool") {
            // Discover live tools/list from COROS server and retry with resolved name
            let liveTools = (try? await listAvailableTools()) ?? []
            if let resolved = resolveLiveToolName(for: name, available: liveTools), resolved != effectiveName {
                return try await callJSONRPC(
                    method: "tools/call",
                    params: [
                        "name": resolved,
                        "arguments": arguments,
                    ],
                    isInitialize: false
                )
            }
            let preview = liveTools.isEmpty ? "none" : liveTools.joined(separator: ", ")
            throw CorosMCPError.jsonRPCError(
                code: code,
                message: "\(name) rejected (\(message)). Live tools[\(liveTools.count)]: \(String(preview.prefix(240)))"
            )
        }
    }

    private func resolveEndpointURL() async -> URL {
        if let resource = await tokenManager.currentTokens()?.mcpResourceURL,
           var comps = URLComponents(string: resource)
        {
            if comps.path.isEmpty || comps.path == "/" {
                comps.path = "/mcp"
            }
            if let url = comps.url {
                return url
            }
        }
        return fallbackEndpointURL
    }

    private func sendNotification(method: String) async throws {
        let token = try await tokenManager.validAccessToken()
        let endpointURL = await resolveEndpointURL()
        let payload: [String: Any] = [
            "jsonrpc": "2.0",
            "method": method,
        ]
        var req = URLRequest(url: endpointURL)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json, text/event-stream", forHTTPHeaderField: "Accept")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue(negotiatedProtocolVersion, forHTTPHeaderField: "Mcp-Protocol-Version")
        if let sid = sessionId {
            req.setValue(sid, forHTTPHeaderField: "Mcp-Session-Id")
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let resp = try await transport.send(req)
        if let sid = resp.headerValue("Mcp-Session-Id"), !sid.isEmpty {
            sessionId = sid
        }
        // Notifications typically return 202 Accepted or 200 OK; non-2xx is logged only if 401/403
        if resp.statusCode == 401 || resp.statusCode == 403 {
            let text = String(data: resp.body, encoding: .utf8) ?? ""
            throw CorosMCPError.httpStatusError(resp.statusCode, "[\(method)] \(text)")
        }
    }

    private func callJSONRPC(
        method: String,
        params: [String: Any],
        isInitialize: Bool
    ) async throws -> Data {
        let token = try await tokenManager.validAccessToken()
        let endpointURL = await resolveEndpointURL()

        let reqId = nextRequestId
        nextRequestId += 1

        let rpcPayload: [String: Any] = [
            "jsonrpc": "2.0",
            "id": reqId,
            "method": method,
            "params": params,
        ]
        let bodyData = try JSONSerialization.data(withJSONObject: rpcPayload)

        let opLabel: String
        if method == "tools/call", let toolName = params["name"] as? String {
            opLabel = "tools/call:\(toolName)"
        } else {
            opLabel = method
        }

        var lastStatus = 0
        for attempt in 0...maxRetries {
            var req = URLRequest(url: endpointURL)
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue("application/json, text/event-stream", forHTTPHeaderField: "Accept")
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            if !isInitialize {
                req.setValue(negotiatedProtocolVersion, forHTTPHeaderField: "Mcp-Protocol-Version")
            }
            if let sid = sessionId, !isInitialize {
                req.setValue(sid, forHTTPHeaderField: "Mcp-Session-Id")
            }
            req.httpBody = bodyData

            let resp = try await transport.send(req)
            lastStatus = resp.statusCode

            if let sid = resp.headerValue("Mcp-Session-Id"), !sid.isEmpty {
                sessionId = sid
            }

            if resp.statusCode == 429 || (500...599).contains(resp.statusCode) {
                if attempt < maxRetries {
                    let delay = baseBackoffNanoseconds << UInt64(min(attempt, 5))
                    try await Task.sleep(nanoseconds: delay)
                    continue
                }
                throw CorosMCPError.retryExhausted(lastStatus: resp.statusCode)
            }

            guard (200..<300).contains(resp.statusCode) else {
                let text = String(data: resp.body, encoding: .utf8) ?? ""
                let wwwAuth = resp.headerValue("WWW-Authenticate") ?? ""
                let detail = [opLabel, text, wwwAuth].filter { !$0.isEmpty }.joined(separator: " | ")
                throw CorosMCPError.httpStatusError(resp.statusCode, detail)
            }

            let contentType = (resp.headerValue("Content-Type") ?? "").lowercased()
            let jsonData: Data
            if contentType.contains("text/event-stream") {
                jsonData = try Self.extractLastSSEJSONFrame(from: resp.body)
            } else {
                jsonData = resp.body
            }

            if let obj = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
               let errObj = obj["error"] as? [String: Any]
            {
                let code = (errObj["code"] as? Int) ?? -1
                let msg = (errObj["message"] as? String) ?? "Unknown MCP JSON-RPC error"
                throw CorosMCPError.jsonRPCError(code: code, message: msg)
            }
            return jsonData
        }
        throw CorosMCPError.retryExhausted(lastStatus: lastStatus)
    }

    /// Parses `text/event-stream` frames (`data: {...}`) and returns the JSON payload frame.
    public static func extractLastSSEJSONFrame(from data: Data) throws -> Data {
        guard let text = String(data: data, encoding: .utf8) else {
            throw CorosMCPError.malformedResponse("Invalid UTF-8 in SSE response")
        }
        var lastPayload: Data?
        var currentLines: [String] = []

        func flushEvent() {
            guard !currentLines.isEmpty else { return }
            let joined = currentLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            currentLines = []
            if !joined.isEmpty, joined != "[DONE]", let d = joined.data(using: .utf8) {
                if (try? JSONSerialization.jsonObject(with: d)) != nil {
                    lastPayload = d
                }
            }
        }

        for rawLine in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = rawLine.trimmingCharacters(in: CharacterSet(charactersIn: "\r"))
            if line.isEmpty {
                flushEvent()
            } else if line.hasPrefix("data:") {
                let payload = String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces)
                currentLines.append(payload)
            }
        }
        flushEvent()

        guard let result = lastPayload else {
            throw CorosMCPError.malformedResponse("No JSON data frame found in SSE response")
        }
        return result
    }

    // MARK: - Chunked Date Range Helper (<= 7d per COROS MCP limits)

    public static func chunkDateRange(startISO: String, endISO: String, maxDaysPerChunk: Int = 7) -> [(startYYYYMMDD: String, endYYYYMMDD: String)] {
        guard let startDate = parseISODate(startISO), let endDate = parseISODate(endISO), startDate <= endDate else {
            return []
        }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!

        var chunks: [(String, String)] = []
        var cursor = startDate
        let span = max(1, maxDaysPerChunk)
        while cursor <= endDate {
            let chunkEndCandidate = cal.date(byAdding: .day, value: span - 1, to: cursor) ?? endDate
            let chunkEnd = min(chunkEndCandidate, endDate)
            chunks.append((formatYYYYMMDD(cursor), formatYYYYMMDD(chunkEnd)))
            guard let next = cal.date(byAdding: .day, value: 1, to: chunkEnd) else { break }
            cursor = next
        }
        return chunks
    }

    // MARK: - High-Level Stream Fetchers

    public func fetchSleepOverview(
        startISO: String,
        endISO: String,
        tzOffsetResolver: CorosTextParsers.TimezoneOffsetResolver = CorosTextParsers.defaultPacificResolver
    ) async throws -> ParsedSleepOverview {
        var allSummaries: [SleepDailySummaryRecord] = []
        var allSegments: [SleepSegmentRecord] = []
        var allPlaceholders: Set<String> = []
        var allWarnings: [String] = []

        for (s, e) in Self.chunkDateRange(startISO: startISO, endISO: endISO, maxDaysPerChunk: 7) {
            let raw = try await callToolRaw(name: "querySleepOverview", arguments: ["startDate": s, "endDate": e])
            let text = try CorosTextParsers.unwrapMCPEnvelopeText(raw)
            let parsed = CorosTextParsers.parseSleepOverview(text, tzOffsetResolver: tzOffsetResolver)
            allSummaries.append(contentsOf: parsed.summaries)
            allSegments.append(contentsOf: parsed.segments)
            allPlaceholders.formUnion(parsed.placeholderDates)
            allWarnings.append(contentsOf: parsed.driftWarnings)
        }
        return ParsedSleepOverview(
            summaries: allSummaries,
            segments: allSegments,
            placeholderDates: allPlaceholders,
            driftWarnings: allWarnings
        )
    }

    public func fetchSleepHrv(startISO: String, endISO: String) async throws -> ParsedSleepHrv {
        var allAssessments: [HRVAssessmentRecord] = []
        var allSamples: [IntradayHRVSample] = []
        var allWarnings: [String] = []

        for (s, e) in Self.chunkDateRange(startISO: startISO, endISO: endISO, maxDaysPerChunk: 7) {
            let raw = try await callToolRaw(name: "querySleepHrv", arguments: ["startDate": s, "endDate": e])
            let text = try CorosTextParsers.unwrapMCPEnvelopeText(raw)
            let parsed = CorosTextParsers.parseSleepHrv(text)
            allAssessments.append(contentsOf: parsed.assessments)
            allSamples.append(contentsOf: parsed.samples)
            allWarnings.append(contentsOf: parsed.driftWarnings)
        }
        return ParsedSleepHrv(assessments: allAssessments, samples: allSamples, driftWarnings: allWarnings)
    }

    public func fetchStressTimeSeries(startISO: String, endISO: String) async throws -> ParsedStressSeries {
        var allSamples: [IntradayStressSample] = []
        var allWarnings: [String] = []

        for (s, e) in Self.chunkDateRange(startISO: startISO, endISO: endISO, maxDaysPerChunk: 7) {
            let raw = try await callToolRaw(name: "queryStressTimeSeries", arguments: ["startDate": s, "endDate": e])
            let text = try CorosTextParsers.unwrapMCPEnvelopeText(raw)
            let parsed = CorosTextParsers.parseStressTimeSeries(text)
            allSamples.append(contentsOf: parsed.samples)
            allWarnings.append(contentsOf: parsed.driftWarnings)
        }
        return ParsedStressSeries(samples: allSamples, driftWarnings: allWarnings)
    }

    public func fetchSportRecords(startISO: String, endISO: String, limit: Int = 50) async throws -> ParsedSportRecords {
        let s = startISO.replacingOccurrences(of: "-", with: "")
        let e = endISO.replacingOccurrences(of: "-", with: "")
        let raw = try await callToolRaw(
            name: "querySportRecords",
            arguments: ["startDate": s, "endDate": e, "limit": limit]
        )
        let text = try CorosTextParsers.unwrapMCPEnvelopeText(raw)
        return CorosTextParsers.parseSportRecords(text)
    }

    public func fetchTrainingLoad(days: Int = 14) async throws -> ParsedTrainingLoad {
        let raw = try await callToolRaw(name: "queryTrainingLoadAssessment", arguments: ["days": days])
        let text = try CorosTextParsers.unwrapMCPEnvelopeText(raw)
        return CorosTextParsers.parseTrainingLoad(text)
    }

    public func fetchRecoveryStatus(calendarDate: String? = nil) async throws -> ParsedRecoveryStatus {
        let raw = try await callToolRaw(name: "queryRecoveryStatus", arguments: [:])
        let text = try CorosTextParsers.unwrapMCPEnvelopeText(raw)
        return CorosTextParsers.parseRecoveryStatus(text, calendarDate: calendarDate ?? todayISOProvider())
    }

    public func fetchDailyHealth(days: Int = 7) async throws -> ParsedDailyHealth {
        let raw = try await callToolRaw(name: "queryDailyHealthData", arguments: ["days": days])
        let text = try CorosTextParsers.unwrapMCPEnvelopeText(raw)
        return CorosTextParsers.parseDailyHealthData(text)
    }

    // MARK: - Quota-Protected .FIT Download (50/day ledger + Skip Persisted)

    /// Downloads raw 1-Hz `.FIT` bytes for `labelId` via `downloadActivityFitFiles` (base64 resource)
    /// or `queryActivityFitFileDownloadUrls` (pre-signed HTTPS URL).
    ///
    /// Hard invariants:
    /// 1. Checks `repository.hasWorkout(id: labelId)` FIRST — if already stored, returns nil/skipped with ZERO network calls and ZERO quota consumed.
    /// 2. Checks `repository.canDownloadFit(todayISO:)` BEFORE calling COROS MCP — throws `.fitDailyQuotaExceeded` on the 51st request of the calendar day.
    public func downloadFitFileIfNeeded(
        labelId: String,
        sportType: Int,
        preferPresignedURL: Bool = false
    ) async throws -> MCPFitDownloadResult? {
        if try await repository.hasWorkout(id: labelId) {
            return nil
        }

        let today = todayISOProvider()
        guard try await repository.canDownloadFit(todayISO: today) else {
            throw CorosMCPError.fitDailyQuotaExceeded(date: today, limit: CorosRepository.fitQuotaDailyLimit)
        }

        // Record quota atomically before/with outbound request so retries never exceed 50/day
        try await repository.recordFitDownload(todayISO: today, count: 1)

        if preferPresignedURL {
            let raw = try await callToolRaw(
                name: "queryActivityFitFileDownloadUrls",
                arguments: ["labelId": labelId, "sportType": sportType, "limit": 1]
            )
            let url = try extractPresignedFitURL(from: raw, workoutId: labelId)
            let dlResp = try await transport.send(URLRequest(url: url))
            guard (200..<300).contains(dlResp.statusCode), !dlResp.body.isEmpty else {
                throw CorosMCPError.httpStatusError(dlResp.statusCode, "Pre-signed FIT download failed")
            }
            return MCPFitDownloadResult(workoutId: labelId, fitBytes: dlResp.body)
        } else {
            let raw = try await callToolRaw(
                name: "downloadActivityFitFiles",
                arguments: ["labelId": labelId, "sportType": sportType, "limit": 1]
            )
            let bytes = try extractEmbeddedFitBlob(from: raw, workoutId: labelId)
            return MCPFitDownloadResult(workoutId: labelId, fitBytes: bytes)
        }
    }

    private func extractEmbeddedFitBlob(from jsonData: Data, workoutId: String) throws -> Data {
        guard let obj = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
            throw CorosMCPError.fitDownloadMissingPayload(workoutId: workoutId)
        }
        let container = (obj["result"] as? [String: Any]) ?? obj
        guard let content = container["content"] as? [[String: Any]] else {
            throw CorosMCPError.fitDownloadMissingPayload(workoutId: workoutId)
        }
        for item in content {
            if let resource = item["resource"] as? [String: Any],
               let blobB64 = resource["blob"] as? String,
               let decoded = Data(base64Encoded: blobB64, options: .ignoreUnknownCharacters),
               !decoded.isEmpty
            {
                return decoded
            }
            if let blobB64 = item["data"] as? String,
               let decoded = Data(base64Encoded: blobB64, options: .ignoreUnknownCharacters),
               !decoded.isEmpty
            {
                return decoded
            }
        }
        throw CorosMCPError.fitDownloadMissingPayload(workoutId: workoutId)
    }

    private func extractPresignedFitURL(from jsonData: Data, workoutId: String) throws -> URL {
        let text = try CorosTextParsers.unwrapMCPEnvelopeText(jsonData)
        guard let regex = try? NSRegularExpression(pattern: #"https://[^\s"<>]+"#),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..<text.endIndex, in: text)),
              let range = Range(match.range, in: text),
              let url = URL(string: String(text[range]))
        else {
            throw CorosMCPError.fitDownloadMissingPayload(workoutId: workoutId)
        }
        return url
    }

    // MARK: - Date Formatting Helpers

    private static func parseISODate(_ iso: String) -> Date? {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        var c = DateComponents()
        c.year = parts[0]; c.month = parts[1]; c.day = parts[2]
        return cal.date(from: c)
    }

    private static func formatYYYYMMDD(_ date: Date) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d%02d%02d", c.year ?? 1970, c.month ?? 1, c.day ?? 1)
    }
}
