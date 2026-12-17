import CryptoKit
import Foundation
import Security

// MARK: - HTTP Transport Abstraction (Testable)

public struct HTTPResponse: Sendable {
    public let statusCode: Int
    public let headers: [String: String]
    public let body: Data

    public init(statusCode: Int, headers: [String: String] = [:], body: Data) {
        self.statusCode = statusCode
        self.headers = headers
        self.body = body
    }

    public func headerValue(_ name: String) -> String? {
        let target = name.lowercased()
        for (k, v) in headers where k.lowercased() == target {
            return v
        }
        return nil
    }
}

public protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> HTTPResponse
}

public final class URLSessionHTTPTransport: HTTPTransport, Sendable {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func send(_ request: URLRequest) async throws -> HTTPResponse {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw OAuthError.invalidServerResponse("Non-HTTP URLResponse")
        }
        var headers: [String: String] = [:]
        for (k, v) in http.allHeaderFields {
            headers[String(describing: k)] = String(describing: v)
        }
        return HTTPResponse(statusCode: http.statusCode, headers: headers, body: data)
    }
}

// MARK: - OAuth Models & Redirect Policy

public enum OAuthRedirectMode: Sendable, Equatable {
    /// Stateless Cloudflare Worker 302 shim (zero paid domain required).
    case cloudflareShim(redirectURL: URL, callbackScheme: String = "coroslab")
    /// iOS 17.4+ Universal Link via `ASWebAuthenticationSession.Callback.https(host:path:)`.
    case universalLink(host: String, path: String)

    public var redirectURIString: String {
        switch self {
        case .cloudflareShim(let url, _):
            return url.absoluteString
        case .universalLink(let host, let path):
            let cleanPath = path.hasPrefix("/") ? path : "/\(path)"
            return "https://\(host)\(cleanPath)"
        }
    }
}

public enum OAuthAuthState: Sendable, Equatable {
    case signedOut
    case authenticated
    case reauthRequired(reason: String)
}

public enum OAuthError: Error, LocalizedError, Sendable, Equatable {
    case notAuthenticated
    case missingRefreshToken
    case reauthRequired(String)
    case discoveryFailed(String)
    case registrationFailed(Int, String)
    case tokenExchangeFailed(Int, String)
    case invalidServerResponse(String)
    case stateMismatch
    case keychainError(Int32)

    public var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "Not signed into COROS."
        case .missingRefreshToken: return "Missing refresh token; reconnect COROS."
        case .reauthRequired(let reason): return "COROS reconnect required: \(reason)"
        case .discoveryFailed(let msg): return "OAuth discovery failed: \(msg)"
        case .registrationFailed(let code, let body): return "OAuth DCR HTTP \(code): \(String(body.prefix(160)))"
        case .tokenExchangeFailed(let code, let body): return "OAuth token HTTP \(code): \(String(body.prefix(160)))"
        case .invalidServerResponse(let msg): return "Invalid OAuth server response: \(msg)"
        case .stateMismatch: return "OAuth state mismatch."
        case .keychainError(let status): return "iOS Keychain error (\(status))."
        }
    }
}

public struct OAuthDiscoveryMetadata: Codable, Sendable, Equatable {
    public let resourceURL: String
    public let issuer: String
    public let authorizationEndpoint: String
    public let tokenEndpoint: String
    public let registrationEndpoint: String?

    public init(
        resourceURL: String,
        issuer: String,
        authorizationEndpoint: String,
        tokenEndpoint: String,
        registrationEndpoint: String?
    ) {
        self.resourceURL = resourceURL
        self.issuer = issuer
        self.authorizationEndpoint = authorizationEndpoint
        self.tokenEndpoint = tokenEndpoint
        self.registrationEndpoint = registrationEndpoint
    }
}

public struct OAuthTokens: Codable, Sendable, Equatable {
    public let clientId: String
    public let mcpResourceURL: String
    public let authorizationEndpoint: String
    public let tokenEndpoint: String
    public let redirectURI: String
    public let accessToken: String
    public let refreshToken: String?
    public let expiresAtEpoch: TimeInterval
    public let scope: String?

    public init(
        clientId: String,
        mcpResourceURL: String,
        authorizationEndpoint: String,
        tokenEndpoint: String,
        redirectURI: String,
        accessToken: String,
        refreshToken: String?,
        expiresAtEpoch: TimeInterval,
        scope: String? = nil
    ) {
        self.clientId = clientId
        self.mcpResourceURL = mcpResourceURL
        self.authorizationEndpoint = authorizationEndpoint
        self.tokenEndpoint = tokenEndpoint
        self.redirectURI = redirectURI
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAtEpoch = expiresAtEpoch
        self.scope = scope
    }

    public func isValid(now: Date = Date(), leewaySeconds: TimeInterval = 300) -> Bool {
        expiresAtEpoch - now.timeIntervalSince1970 > leewaySeconds
    }
}

public struct OAuthAuthorizationRequest: Sendable, Equatable {
    public let authorizeURL: URL
    public let state: String
    public let codeVerifier: String
    public let redirectMode: OAuthRedirectMode
    public let clientId: String
    public let discovery: OAuthDiscoveryMetadata
}

// MARK: - PKCE S256 Generator (CryptoKit)

public enum PKCEGenerator: Sendable {
    public struct Pair: Sendable, Equatable {
        public let verifier: String
        public let challenge: String
    }

    public static func generate() -> Pair {
        var bytes = [UInt8](repeating: 0, count: 32)
        for i in 0..<bytes.count {
            bytes[i] = UInt8.random(in: 0...255)
        }
        let verifier = base64URLEncode(Data(bytes))
        let challenge = s256Challenge(for: verifier)
        return Pair(verifier: verifier, challenge: challenge)
    }

    public static func s256Challenge(for verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        return base64URLEncode(Data(digest))
    }

    public static func base64URLEncode(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

// MARK: - Token Storage (Keychain + Injectable InMemory for Tests)

public protocol TokenStore: Sendable {
    func loadTokens() throws -> OAuthTokens?
    func saveTokens(_ tokens: OAuthTokens) throws
    func clearTokens() throws
}

/// Persists OAuth tokens in Keychain using `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`
/// so background sync wakeups can read tokens while locked without syncing to iCloud Keychain.
public final class KeychainTokenStore: TokenStore, Sendable {
    private let service: String
    private let account: String

    public init(service: String = "com.coroslab.oauth", account: String = "coros_mcp_tokens") {
        self.service = service
        self.account = account
    }

    public func loadTokens() throws -> OAuthTokens? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw OAuthError.keychainError(status)
        }
        return try JSONDecoder().decode(OAuthTokens.self, from: data)
    }

    public func saveTokens(_ tokens: OAuthTokens) throws {
        let data = try JSONEncoder().encode(tokens)
        let baseQuery: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
        ]
        SecItemDelete(baseQuery as CFDictionary)
        var addQuery = baseQuery
        addQuery[kSecValueData] = data
        addQuery[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(addQuery as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw OAuthError.keychainError(status)
        }
    }

    public func clearTokens() throws {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw OAuthError.keychainError(status)
        }
    }
}

/// Thread-safe in-memory token store for deterministic unit testing.
public final class InMemoryTokenStore: TokenStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: OAuthTokens?

    public init(initial: OAuthTokens? = nil) {
        self.stored = initial
    }

    public func loadTokens() throws -> OAuthTokens? {
        lock.lock()
        defer { lock.unlock() }
        return stored
    }

    public func saveTokens(_ tokens: OAuthTokens) throws {
        lock.lock()
        defer { lock.unlock() }
        stored = tokens
    }

    public func clearTokens() throws {
        lock.lock()
        defer { lock.unlock() }
        stored = nil
    }
}

// MARK: - OAuthTokenManager Actor (RFC 9728 + RFC 7591 + Single-Flight Refresh)

public actor OAuthTokenManager {
    public static let defaultEntrypointURL = URL(string: "https://mcp.coros.com/mcp")!
    public static let defaultScope = "openid mcp.tools offline_access"

    private let entrypointURL: URL
    private let redirectMode: OAuthRedirectMode
    private let tokenStore: any TokenStore
    private let transport: any HTTPTransport
    private let nowProvider: @Sendable () -> Date

    private var cachedTokens: OAuthTokens?
    private var inFlightRefresh: Task<OAuthTokens, any Error>?
    public private(set) var authState: OAuthAuthState

    public init(
        entrypointURL: URL = OAuthTokenManager.defaultEntrypointURL,
        redirectMode: OAuthRedirectMode,
        tokenStore: any TokenStore = KeychainTokenStore(),
        transport: any HTTPTransport = URLSessionHTTPTransport(),
        nowProvider: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.entrypointURL = entrypointURL
        self.redirectMode = redirectMode
        self.tokenStore = tokenStore
        self.transport = transport
        self.nowProvider = nowProvider
        let loaded = try? tokenStore.loadTokens()
        self.cachedTokens = loaded
        self.authState = loaded != nil ? .authenticated : .signedOut
    }

    public func currentTokens() -> OAuthTokens? {
        cachedTokens
    }

    public func signOut() throws {
        inFlightRefresh?.cancel()
        inFlightRefresh = nil
        cachedTokens = nil
        try tokenStore.clearTokens()
        authState = .signedOut
    }

    // MARK: - RFC 9728 Discovery

    public func discoverEndpoints() async throws -> OAuthDiscoveryMetadata {
        // Step 1: Probe protected resource metadata via /.well-known/oauth-protected-resource/mcp
        // (or WWW-Authenticate resource_metadata header if entrypoint redirects/401s).
        var components = URLComponents(url: entrypointURL, resolvingAgainstBaseURL: false)
        components?.path = "/.well-known/oauth-protected-resource/mcp"
        guard let prmURL = components?.url else {
            throw OAuthError.discoveryFailed("Invalid entrypoint URL")
        }

        let prmResp = try await transport.send(URLRequest(url: prmURL))
        guard (200..<300).contains(prmResp.statusCode),
              let prmObj = try? JSONSerialization.jsonObject(with: prmResp.body) as? [String: Any],
              let resourceURL = prmObj["resource"] as? String,
              let authServers = prmObj["authorization_servers"] as? [String],
              let authServerBase = authServers.first
        else {
            throw OAuthError.discoveryFailed("Protected resource discovery failed (HTTP \(prmResp.statusCode))")
        }

        // Step 2: Fetch /.well-known/oauth-authorization-server from authorization_servers[0]
        let trimmedBase = authServerBase.hasSuffix("/") ? String(authServerBase.dropLast()) : authServerBase
        guard let asURL = URL(string: "\(trimmedBase)/.well-known/oauth-authorization-server") else {
            throw OAuthError.discoveryFailed("Invalid authorization_server URL \(authServerBase)")
        }

        let asResp = try await transport.send(URLRequest(url: asURL))
        guard (200..<300).contains(asResp.statusCode),
              let asObj = try? JSONSerialization.jsonObject(with: asResp.body) as? [String: Any],
              let issuer = asObj["issuer"] as? String,
              let authEndpoint = asObj["authorization_endpoint"] as? String,
              let tokenEndpoint = asObj["token_endpoint"] as? String
        else {
            throw OAuthError.discoveryFailed("Authorization server metadata failed (HTTP \(asResp.statusCode))")
        }

        return OAuthDiscoveryMetadata(
            resourceURL: resourceURL,
            issuer: issuer,
            authorizationEndpoint: authEndpoint,
            tokenEndpoint: tokenEndpoint,
            registrationEndpoint: asObj["registration_endpoint"] as? String
        )
    }

    // MARK: - RFC 7591 Open Dynamic Client Registration

    public func registerPublicClient(
        discovery: OAuthDiscoveryMetadata,
        clientName: String = "CorosLab iOS"
    ) async throws -> String {
        guard let regEndpoint = discovery.registrationEndpoint,
              let regURL = URL(string: regEndpoint)
        else {
            throw OAuthError.discoveryFailed("Missing registration_endpoint")
        }

        let payload: [String: Any] = [
            "client_name": clientName,
            "redirect_uris": [redirectMode.redirectURIString],
            "grant_types": ["authorization_code", "refresh_token"],
            "response_types": ["code"],
            "token_endpoint_auth_method": "none",
            "scope": Self.defaultScope,
        ]
        var req = URLRequest(url: regURL)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let resp = try await transport.send(req)
        guard (200..<300).contains(resp.statusCode),
              let obj = try? JSONSerialization.jsonObject(with: resp.body) as? [String: Any],
              let clientId = obj["client_id"] as? String, !clientId.isEmpty
        else {
            let bodyText = String(data: resp.body, encoding: .utf8) ?? ""
            throw OAuthError.registrationFailed(resp.statusCode, bodyText)
        }
        return clientId
    }

    // MARK: - Authorization Code + PKCE Flow

    public func prepareAuthorizationRequest(clientName: String = "CorosLab iOS") async throws -> OAuthAuthorizationRequest {
        let discovery = try await discoverEndpoints()
        let clientId = try await registerPublicClient(discovery: discovery, clientName: clientName)
        let pkce = PKCEGenerator.generate()
        let state = PKCEGenerator.generate().verifier

        guard var comps = URLComponents(string: discovery.authorizationEndpoint) else {
            throw OAuthError.discoveryFailed("Invalid authorization_endpoint")
        }
        comps.queryItems = [
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: redirectMode.redirectURIString),
            URLQueryItem(name: "scope", value: Self.defaultScope),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "code_challenge", value: pkce.challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
        ]
        guard let url = comps.url else {
            throw OAuthError.discoveryFailed("Could not assemble authorization URL")
        }
        return OAuthAuthorizationRequest(
            authorizeURL: url,
            state: state,
            codeVerifier: pkce.verifier,
            redirectMode: redirectMode,
            clientId: clientId,
            discovery: discovery
        )
    }

    public func exchangeAuthorizationCode(
        code: String,
        returnedState: String,
        request: OAuthAuthorizationRequest
    ) async throws -> OAuthTokens {
        guard returnedState == request.state else {
            throw OAuthError.stateMismatch
        }
        guard let tokenURL = URL(string: request.discovery.tokenEndpoint) else {
            throw OAuthError.discoveryFailed("Invalid token_endpoint")
        }

        let form = Self.formURLEncoded([
            ("grant_type", "authorization_code"),
            ("code", code),
            ("client_id", request.clientId),
            ("redirect_uri", request.redirectMode.redirectURIString),
            ("code_verifier", request.codeVerifier),
        ])
        var req = URLRequest(url: tokenURL)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = Data(form.utf8)

        let resp = try await transport.send(req)
        guard (200..<300).contains(resp.statusCode),
              let obj = try? JSONSerialization.jsonObject(with: resp.body) as? [String: Any],
              let accessToken = obj["access_token"] as? String
        else {
            let bodyText = String(data: resp.body, encoding: .utf8) ?? ""
            throw OAuthError.tokenExchangeFailed(resp.statusCode, bodyText)
        }

        let expiresIn = (obj["expires_in"] as? Double) ?? Double((obj["expires_in"] as? Int) ?? 3600)
        let tokens = OAuthTokens(
            clientId: request.clientId,
            mcpResourceURL: request.discovery.resourceURL,
            authorizationEndpoint: request.discovery.authorizationEndpoint,
            tokenEndpoint: request.discovery.tokenEndpoint,
            redirectURI: request.redirectMode.redirectURIString,
            accessToken: accessToken,
            refreshToken: obj["refresh_token"] as? String,
            expiresAtEpoch: nowProvider().timeIntervalSince1970 + expiresIn,
            scope: obj["scope"] as? String
        )
        try tokenStore.saveTokens(tokens)
        cachedTokens = tokens
        authState = .authenticated
        return tokens
    }

    // MARK: - Single-Flight Proactive Refresh

    /// Returns a valid access token. If expiring within `leewaySeconds`, coalesces all concurrent callers
    /// onto a SINGLE `inFlightRefresh` task so single-use rotating refresh tokens are NEVER double-spent!
    public func validAccessToken(leewaySeconds: TimeInterval = 300) async throws -> String {
        if cachedTokens == nil {
            cachedTokens = try tokenStore.loadTokens()
        }
        guard let current = cachedTokens else {
            authState = .signedOut
            throw OAuthError.notAuthenticated
        }
        if current.isValid(now: nowProvider(), leewaySeconds: leewaySeconds) {
            return current.accessToken
        }

        // Single-flight coalescing: share in-flight refresh task across all concurrent callers
        if let existingTask = inFlightRefresh {
            let refreshed = try await existingTask.value
            return refreshed.accessToken
        }

        let refreshTask = Task<OAuthTokens, any Error> { [transport, nowProvider] in
            try await Self.performRefreshRequest(
                current: current,
                transport: transport,
                nowProvider: nowProvider
            )
        }
        inFlightRefresh = refreshTask

        do {
            let refreshed = try await refreshTask.value
            inFlightRefresh = nil
            cachedTokens = refreshed
            try tokenStore.saveTokens(refreshed)
            authState = .authenticated
            return refreshed.accessToken
        } catch let err as OAuthError {
            inFlightRefresh = nil
            if case .reauthRequired(let reason) = err {
                authState = .reauthRequired(reason: reason)
            }
            throw err
        } catch {
            inFlightRefresh = nil
            throw error
        }
    }

    private static func performRefreshRequest(
        current: OAuthTokens,
        transport: any HTTPTransport,
        nowProvider: @Sendable () -> Date
    ) async throws -> OAuthTokens {
        guard let refreshToken = current.refreshToken, !refreshToken.isEmpty else {
            throw OAuthError.missingRefreshToken
        }
        guard let tokenURL = URL(string: current.tokenEndpoint) else {
            throw OAuthError.discoveryFailed("Invalid token_endpoint")
        }

        let form = formURLEncoded([
            ("grant_type", "refresh_token"),
            ("refresh_token", refreshToken),
            ("client_id", current.clientId),
        ])
        var req = URLRequest(url: tokenURL)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.httpBody = Data(form.utf8)

        let resp = try await transport.send(req)
        let obj = try? JSONSerialization.jsonObject(with: resp.body) as? [String: Any]

        if resp.statusCode == 400 || resp.statusCode == 401 {
            let errCode = (obj?["error"] as? String) ?? ""
            let errDesc = (obj?["error_description"] as? String) ?? String(data: resp.body, encoding: .utf8) ?? ""
            if errCode == "invalid_grant" || errDesc.lowercased().contains("invalid_grant") {
                throw OAuthError.reauthRequired("invalid_grant: \(errDesc)")
            }
            throw OAuthError.tokenExchangeFailed(resp.statusCode, errDesc)
        }

        guard (200..<300).contains(resp.statusCode),
              let json = obj,
              let newAccess = json["access_token"] as? String
        else {
            let bodyText = String(data: resp.body, encoding: .utf8) ?? ""
            throw OAuthError.tokenExchangeFailed(resp.statusCode, bodyText)
        }

        let expiresIn = (json["expires_in"] as? Double) ?? Double((json["expires_in"] as? Int) ?? 3600)
        // Always persist rotated refresh token if server issued a new one
        let rotatedRefresh = (json["refresh_token"] as? String) ?? current.refreshToken

        return OAuthTokens(
            clientId: current.clientId,
            mcpResourceURL: current.mcpResourceURL,
            authorizationEndpoint: current.authorizationEndpoint,
            tokenEndpoint: current.tokenEndpoint,
            redirectURI: current.redirectURI,
            accessToken: newAccess,
            refreshToken: rotatedRefresh,
            expiresAtEpoch: nowProvider().timeIntervalSince1970 + expiresIn,
            scope: (json["scope"] as? String) ?? current.scope
        )
    }

    private static func formURLEncoded(_ pairs: [(String, String)]) -> String {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "+&=")
        return pairs.map { k, v in
            let ek = k.addingPercentEncoding(withAllowedCharacters: allowed) ?? k
            let ev = v.addingPercentEncoding(withAllowedCharacters: allowed) ?? v
            return "\(ek)=\(ev)"
        }.joined(separator: "&")
    }
}
