import AuthenticationServices
import Foundation
import Observation
import UIKit

enum ChatGPTError: Error, Equatable {
    case cancelled, denied, planMissing, notEligible, limitReached, signInAgain, wrongAccount
    case unavailable, offline, unsupported, failed(String)

    var message: String {
        switch self {
        case .cancelled: "Giriş yarıda kaldı."
        case .denied: "ChatGPT planını kullanma izni verilmedi. Program hazırlamak için bu izin gerekiyor."
        case .planMissing: "Bu hesapta plan kullanımı açılamadı. Bunun için ChatGPT Plus veya Pro gerekiyor."
        case .notEligible: "Bu ChatGPT hesabı ya da bölge, planın başka uygulamalarda kullanılmasına izin vermiyor."
        case .limitReached: "ChatGPT kullanım sınırına ulaştın. Sınırı ChatGPT ayarlarından görebilirsin."
        case .signInAgain: "ChatGPT oturumu kapanmış. Yeniden giriş yap."
        case .wrongAccount: "Farklı bir hesapla girildi. Önceki hesabınla gir ya da “Başka hesapla gir” seçeneğini kullan."
        case .unavailable: "ChatGPT şu an yanıt vermiyor. Biraz sonra yeniden dene."
        case .offline: "İnternet bağlantısı yok."
        case .unsupported: "ChatGPT bu isteği kabul etmedi."
        case .failed(let detail): "ChatGPT hatası: \(detail)"
        }
    }

    init(_ error: Error) {
        if let error = error as? ChatGPTError { self = error; return }
        switch (error as? URLError)?.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed: self = .offline
        case .some: self = .unavailable
        case nil: self = .failed(error.localizedDescription)
        }
    }
}

/// "Sign in with ChatGPT" with plan usage: OpenAI's flow for open-source and personal apps.
/// https://developers.openai.com/siwc/token-sharing-open-source
@Observable
final class ChatGPTAccount: NSObject {
    private struct Record: Codable {
        var clientID: String
        var subject: String
        var email: String?
        var idToken: String?
        var accessToken: String?
        var refreshToken: String?
        var expiresAt: Date
        var signedIn: Bool { accessToken != nil }
    }

    private struct TokenResponse: Decodable {
        let access_token: String
        let refresh_token: String?
        let id_token: String?
        let expires_in: Double?
        let scope: String?
    }

    private static let authorizeURL = "https://auth.openai.com/api/accounts/authorize"
    private static let tokenURL = URL(string: "https://auth.openai.com/api/accounts/oauth/token")!
    private static let revokeURL = URL(string: "https://auth.openai.com/api/accounts/oauth/revoke")!
    private static let keysURL = URL(string: "https://auth.openai.com/.well-known/jwks.json")!
    private static let resource = "https://api.openai.com/v1"
    private static let planScope = "chatgpt.tokens.use.direct"
    private static let scopes = "openid profile email offline_access resource.invoke \(planScope)"

    private var record: Record?
    private(set) var isSigningIn = false
    @ObservationIgnored private var webSession: ASWebAuthenticationSession?
    @ObservationIgnored private var refreshing: Task<String, Error>?

    var isSignedIn: Bool { record?.signedIn ?? false }
    var email: String? { record?.email }
    var knowsAccount: Bool { record != nil }

    override init() {
        super.init()
        record = Keychain.data("account").flatMap { try? JSONDecoder().decode(Record.self, from: $0) }
    }

    /// Opaque name of this installation; required by OpenAI, says nothing about the person.
    private var hostID: String {
        if let data = Keychain.data("host") { return String(decoding: data, as: UTF8.self) }
        let id = "urn:uuid:" + UUID().uuidString.lowercased()
        Keychain.set(Data(id.utf8), for: "host")
        return id
    }

    // MARK: Sign in

    func signIn(newAccount: Bool = false) async throws {
        guard !isSigningIn else { return }
        isSigningIn = true
        defer { isSigningIn = false }

        let known = newAccount ? nil : record
        let state = OAuthRandom.token(), nonce = OAuthRandom.token(), verifier = OAuthRandom.token()
        let server = LoopbackServer()
        defer { server.stop() }
        let (callbacks, feed) = AsyncThrowingStream.makeStream(of: URLComponents.self)
        let port = try await server.start { feed.yield($0) }
        let redirect = "http://127.0.0.1:\(port)\(LoopbackServer.path)"

        var query = [
            "client_id": known?.clientID ?? "dynamic_agent_client",
            "ext_agent_host_id": hostID,
            "response_type": "code",
            "redirect_uri": redirect,
            "scope": Self.scopes,
            "resource": Self.resource,
            "state": state,
            "nonce": nonce,
            "code_challenge_method": "S256",
            "code_challenge": OAuthRandom.challenge(for: verifier),
        ]
        if let known {
            query["id_token_hint"] = known.idToken
            query["login_hint"] = known.email
        } else {
            query["agent_name_hint"] = "Overload"
        }
        let url = URL(string: Self.authorizeURL + "?" + Self.form(query))!
        openBrowser(url) { feed.finish(throwing: $0) }
        defer { webSession?.cancel(); webSession = nil }

        var reply: URLComponents?
        for try await callback in callbacks { reply = callback; break }
        guard let reply else { throw ChatGPTError.cancelled }
        let items = Dictionary((reply.queryItems ?? []).map { ($0.name, $0.value ?? "") }, uniquingKeysWith: { first, _ in first })
        guard items["state"] == state else { throw ChatGPTError.failed("yanıt bu girişe ait değil") }
        if let error = items["error"] { throw error == "access_denied" ? ChatGPTError.denied : .failed(error) }
        // The query uses "+" for spaces in scope only; codes and client IDs contain none.
        guard let code = items["code"], let clientID = known?.clientID ?? items["client_id"], !clientID.isEmpty,
              items["client_id"] == nil || items["client_id"] == clientID
        else { throw ChatGPTError.failed("eksik yanıt") }

        let tokens = try await requestTokens([
            "grant_type": "authorization_code", "client_id": clientID, "code": code,
            "code_verifier": verifier, "redirect_uri": redirect, "resource": Self.resource,
        ], onInvalidGrant: .planMissing)
        guard let idToken = tokens.id_token else { throw ChatGPTError.failed("kimlik bilgisi yok") }
        let (keys, _) = try await URLSession.shared.data(from: Self.keysURL)
        let identity: IDToken
        do {
            identity = try IDToken(idToken, keySet: keys, audience: clientID, nonce: nonce)
        } catch { throw ChatGPTError.failed("kimlik doğrulanamadı") }
        if let known, known.subject != identity.subject { throw ChatGPTError.wrongAccount }
        guard (tokens.scope ?? "").split(separator: " ").contains(Substring(Self.planScope)) else { throw ChatGPTError.denied }

        save(Record(clientID: clientID, subject: identity.subject, email: identity.email, idToken: idToken,
                    accessToken: tokens.access_token, refreshToken: tokens.refresh_token,
                    expiresAt: .now.addingTimeInterval(tokens.expires_in ?? 3600)))
    }

    private func openBrowser(_ url: URL, onEnd: @escaping @Sendable (Error) -> Void) {
        // The redirect goes to the loopback server, so the custom scheme is never used.
        let session = ASWebAuthenticationSession(url: url, callback: .customScheme("overload-unused")) { @Sendable _, error in
            onEnd((error as? ASWebAuthenticationSessionError)?.code == .canceledLogin ? ChatGPTError.cancelled
                  : .failed(error?.localizedDescription ?? "tarayıcı kapandı"))
        }
        session.presentationContextProvider = self
        webSession = session
        if !session.start() { onEnd(ChatGPTError.failed("tarayıcı açılamadı")) }
    }

    // MARK: Tokens

    /// A valid access token; renews it when it is about to expire. Renewals never run in parallel.
    func accessToken(forceRefresh: Bool = false) async throws -> String {
        guard let record, let token = record.accessToken else { throw ChatGPTError.signInAgain }
        if !forceRefresh, record.expiresAt > .now.addingTimeInterval(120) { return token }
        if let refreshing { return try await refreshing.value }
        let task = Task { try await refresh() }
        refreshing = task
        defer { refreshing = nil }
        return try await task.value
    }

    private func refresh() async throws -> String {
        guard var record, let refreshToken = record.refreshToken else {
            clearTokens()
            throw ChatGPTError.signInAgain
        }
        do {
            let tokens = try await requestTokens([
                "grant_type": "refresh_token", "client_id": record.clientID,
                "refresh_token": refreshToken, "resource": Self.resource,
            ], onInvalidGrant: .signInAgain)
            // Signed out while waiting.
            guard self.record?.refreshToken == refreshToken else { throw ChatGPTError.signInAgain }
            record.accessToken = tokens.access_token
            record.refreshToken = tokens.refresh_token ?? refreshToken
            record.idToken = tokens.id_token ?? record.idToken
            record.expiresAt = .now.addingTimeInterval(tokens.expires_in ?? 3600)
            save(record)
            return tokens.access_token
        } catch ChatGPTError.signInAgain {
            clearTokens()
            throw ChatGPTError.signInAgain
        }
    }

    private func requestTokens(_ fields: [String: String], onInvalidGrant: ChatGPTError) async throws -> TokenResponse {
        let (data, status) = try await post(Self.tokenURL, fields)
        if status == 200 { return try JSONDecoder().decode(TokenResponse.self, from: data) }
        let body = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        let code = body?["error"] as? String ?? (body?["error"] as? [String: Any])?["code"] as? String ?? ""
        let deadGrant = ["invalid_grant", "invalid_refresh_token", "token_expired", "refresh_token_expired",
                         "refresh_token_invalidated", "refresh_token_reused"]
        if deadGrant.contains(code) { throw onInvalidGrant }
        if status >= 500 { throw ChatGPTError.unavailable }
        throw ChatGPTError.failed(code.isEmpty ? "HTTP \(status)" : code)
    }

    /// Returns false when OpenAI could not be told to end the session.
    @discardableResult
    func signOut() async -> Bool {
        guard let record, let token = record.refreshToken else { clearTokens(); return true }
        clearTokens()
        let fields = ["token": token, "token_type_hint": "refresh_token", "client_id": record.clientID]
        for attempt in 0..<3 {
            if attempt > 0 { try? await Task.sleep(for: .seconds(attempt)) }
            if let (_, status) = try? await post(Self.revokeURL, fields), status == 200 { return true }
        }
        return false
    }

    private func clearTokens() {
        guard var record else { return }
        // Client ID and account stay, so signing in again reuses the same registration.
        record.accessToken = nil
        record.refreshToken = nil
        record.idToken = nil
        save(record)
    }

    private func save(_ record: Record) {
        self.record = record
        if let data = try? JSONEncoder().encode(record) { Keychain.set(data, for: "account") }
    }

    private func post(_ url: URL, _ fields: [String: String]) async throws -> (Data, Int) {
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = Data(Self.form(fields).utf8)
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }

    private static func form(_ fields: [String: String]) -> String {
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return fields.sorted { $0.key < $1.key }
            .map { "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")" }
            .joined(separator: "&")
    }
}

extension ChatGPTAccount: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? ASPresentationAnchor(windowScene: scenes[0])
    }
}
