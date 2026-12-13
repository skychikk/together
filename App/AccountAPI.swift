import AuthenticationServices
import CryptoKit
import Foundation
import Security
import UIKit

struct TogetherSession: Codable {
    struct User: Codable {
        let id: UUID
        let email: String?
    }

    let access_token: String
    let refresh_token: String
    let expires_at: Int?
    let user: User

    var valid: Bool { Double(expires_at ?? 0) > Date.now.timeIntervalSince1970 + 60 }
}

enum AccountAPI {
    struct Failure: LocalizedError {
        let status: Int
        let code: String?
        var errorDescription: String? {
            switch code {
            case "email_not_confirmed": return "Сначала подтверди почту кодом из письма."
            case "invalid_credentials": return "Неверная почта или пароль."
            case "user_already_exists", "email_exists": return "Эта почта уже зарегистрирована. Войди в аккаунт."
            case "otp_expired": return "Код неверный или уже истёк. Запроси новый."
            case "weak_password": return "Придумай более надёжный пароль."
            case "validation_failed": return "Проверь почту и введённые данные."
            default:
                if status == 429 { return "Слишком много попыток. Попробуй немного позже." }
                return "Сервер аккаунтов ответил ошибкой (\(status)). Попробуй снова."
            }
        }
    }

    private struct ErrorBody: Decodable { let code: String?; let error_code: String? }
    private struct Settings: Decodable { let external: [String: Bool] }

    static let redirect = "together-couple://auth"

    static func sendRegistration(email: String, password: String) async throws {
        _ = try await request("auth/v1/signup", method: "POST", object: ["email": email, "password": password])
    }

    static func resend(email: String) async throws {
        _ = try await request("auth/v1/resend", method: "POST", object: ["email": email, "type": "signup"])
    }

    static func verify(email: String, code: String) async throws -> TogetherSession {
        let data = try await request("auth/v1/verify", method: "POST",
                                     object: ["email": email, "token": code, "type": "email"])
        return try JSONDecoder().decode(TogetherSession.self, from: data)
    }

    static func signIn(email: String, password: String) async throws -> TogetherSession {
        try await token("password", ["email": email, "password": password])
    }

    static func refresh(_ session: TogetherSession) async throws -> TogetherSession {
        try await token("refresh_token", ["refresh_token": session.refresh_token])
    }

    static func canSignInWithGoogle() async -> Bool {
        guard let data = try? await request("auth/v1/settings"),
              let settings = try? JSONDecoder().decode(Settings.self, from: data) else { return false }
        return settings.external["google"] == true
    }

    static func googleURL(challenge: String) throws -> URL {
        try endpoint("auth/v1/authorize", [
            .init(name: "provider", value: "google"),
            .init(name: "redirect_to", value: redirect),
            .init(name: "code_challenge", value: challenge),
            .init(name: "code_challenge_method", value: "s256")
        ])
    }

    static func exchange(code: String, verifier: String) async throws -> TogetherSession {
        try await token("pkce", ["auth_code": code, "code_verifier": verifier])
    }

    static func logout(_ session: TogetherSession) async throws {
        _ = try await request("auth/v1/logout", method: "POST",
                              query: [.init(name: "scope", value: "local")], session: session)
    }

    static func request(
        _ path: String, method: String = "GET", query: [URLQueryItem] = [],
        object: [String: String]? = nil, body: Data? = nil, session: TogetherSession? = nil,
        prefer: String? = nil
    ) async throws -> Data {
        var request = URLRequest(url: try endpoint(path, query), timeoutInterval: 25)
        request.httpMethod = method
        request.setValue(Cloud.key, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let session { request.setValue("Bearer " + session.access_token, forHTTPHeaderField: "Authorization") }
        if let prefer { request.setValue(prefer, forHTTPHeaderField: "Prefer") }
        request.httpBody = try object.map { try JSONEncoder().encode($0) } ?? body
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            let error = try? JSONDecoder().decode(ErrorBody.self, from: data)
            throw Failure(status: status, code: error?.error_code ?? error?.code)
        }
        return data
    }

    private static func token(_ type: String, _ body: [String: String]) async throws -> TogetherSession {
        let data = try await request("auth/v1/token", method: "POST",
                                     query: [.init(name: "grant_type", value: type)], object: body)
        return try JSONDecoder().decode(TogetherSession.self, from: data)
    }

    private static func endpoint(_ path: String, _ query: [URLQueryItem]) throws -> URL {
        guard var url = URLComponents(string: Cloud.url + "/" + path) else { throw URLError(.badURL) }
        if !query.isEmpty { url.queryItems = query }
        guard let result = url.url else { throw URLError(.badURL) }
        return result
    }
}

enum AccountKeychain {
    private static let key: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.vlad.together.account",
        kSecAttrAccount as String: "active"
    ]

    static func read() -> TogetherSession? {
        var query = key
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let bytes = result as? Data else { return nil }
        return try? JSONDecoder().decode(TogetherSession.self, from: bytes)
    }

    static func save(_ session: TogetherSession) throws {
        let bytes = try JSONEncoder().encode(session)
        let status = SecItemUpdate(key as CFDictionary, [kSecValueData as String: bytes] as CFDictionary)
        if status == errSecSuccess { return }
        guard status == errSecItemNotFound else { throw CocoaError(.fileWriteUnknown) }
        var query = key
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        query[kSecValueData as String] = bytes
        guard SecItemAdd(query as CFDictionary, nil) == errSecSuccess else { throw CocoaError(.fileWriteUnknown) }
    }

    static func clear() throws {
        let status = SecItemDelete(key as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw CocoaError(.fileWriteUnknown) }
    }
}

@MainActor
final class TogetherGoogleLogin: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var webSession: ASWebAuthenticationSession?
    private var continuation: CheckedContinuation<URL, Error>?

    func signIn() async throws -> TogetherSession {
        guard continuation == nil else { throw CancellationError() }
        var bytes = Data(count: 32)
        let status = bytes.withUnsafeMutableBytes { raw -> OSStatus in
            guard let start = raw.baseAddress else { return errSecAllocate }
            return SecRandomCopyBytes(kSecRandomDefault, raw.count, start)
        }
        guard status == errSecSuccess else { throw CocoaError(.fileReadUnknown) }
        let verifier = base64URL(bytes)
        let challenge = base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))
        let url = try AccountAPI.googleURL(challenge: challenge)
        let callback = try await withCheckedThrowingContinuation { (reply: CheckedContinuation<URL, Error>) in
            continuation = reply
            let web = ASWebAuthenticationSession(url: url, callbackURLScheme: "together-couple") { [weak self] url, error in
                Task { @MainActor in
                    if let url { self?.finish(.success(url)) }
                    else { self?.finish(.failure(error ?? CancellationError())) }
                }
            }
            web.presentationContextProvider = self
            webSession = web
            if !web.start() { finish(.failure(URLError(.cannotConnectToHost))) }
        }
        guard callback.scheme == "together-couple", callback.host == "auth",
              let components = URLComponents(url: callback, resolvingAgainstBaseURL: false),
              let code = components.queryItems?.first(where: { $0.name == "code" })?.value,
              !code.isEmpty else { throw URLError(.userAuthenticationRequired) }
        return try await AccountAPI.exchange(code: code, verifier: verifier)
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })?.windows.first(where: { $0.isKeyWindow })
            ?? ASPresentationAnchor()
    }

    private func finish(_ result: Result<URL, Error>) {
        let reply = continuation
        continuation = nil
        webSession = nil
        reply?.resume(with: result)
    }

    private func base64URL(_ bytes: Data) -> String {
        bytes.base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }
}

/// Копия главного (пара, роль, аккаунт, код телефона) в Связке ключей: она переживает переустановку
/// через Sideloadly, даже если общая папка App Group пришла пустой. Без неё слетал партнёр и вход.
enum StateBackup {
    private static let keys = ["account.active", "account.claimed", "account.guest.profile", "pair", "role", "start",
                               "pairSpace.device", "pairSpace.profile.name", "pairSpace.profile.avatar", Theme.key, Theme.appearanceKey]
    private static let key: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "com.vlad.together.state",
        kSecAttrAccount as String: "backup"
    ]

    private static func read() -> [String: Any]? {
        var query = key
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let bytes = result as? Data else { return nil }
        return (try? PropertyListSerialization.propertyList(from: bytes, format: nil)) as? [String: Any]
    }

    /// Пишем, только когда что-то поменялось.
    static func save() {
        let prefs = Store.defaults
        var state: [String: Any] = [:]
        for name in keys { if let value = prefs.object(forKey: name) { state[name] = value } }
        guard state["pairSpace.device"] != nil,
              let bytes = try? PropertyListSerialization.data(fromPropertyList: state, format: .binary, options: 0) else { return }
        if let old = read(), (try? PropertyListSerialization.data(fromPropertyList: old, format: .binary, options: 0)) == bytes { return }
        if SecItemUpdate(key as CFDictionary, [kSecValueData as String: bytes] as CFDictionary) == errSecItemNotFound {
            var query = key
            query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            query[kSecValueData as String] = bytes
            SecItemAdd(query as CFDictionary, nil)
        }
    }

    /// При запуске: если у телефона нет даже своего кода устройства — папка пустая после переустановки, возвращаем копию.
    static func restoreIfNeeded() {
        let prefs = Store.defaults
        guard prefs.string(forKey: "pairSpace.device") == nil else { return }
        guard let state = read() else { PairLog.note("Настройки пустые, копии в Связке ключей нет"); return }
        for (name, value) in state where keys.contains(name) { prefs.set(value, forKey: name) }
        PairLog.note("Настройки были пустые — вернул копию из Связки ключей: \(PairLog.state)")
    }
}
