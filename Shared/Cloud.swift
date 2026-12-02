import Foundation

/// Связь с сервером Supabase через его функции (см. supabase.sql).
enum Cloud {
    // Заполняется из Supabase → Project Settings → API Keys. Publishable-ключ можно хранить в приложении.
    static let url = "https://wtnffiydgtuxhdplitcm.supabase.co"
    static let key = "sb_publishable_EB5CNSJq6tTdYtTmA3BitQ_2b29uvAs"

    struct Row: Decodable {
        let day: String
        let caption: String
        let has_photo: Bool
        let ver: Int64
        let note_boy: String?
        let note_girl: String?
    }

    struct Failure: LocalizedError {
        let errorDescription: String?
    }

    static func call<T: Decodable>(_ function: String, _ args: [String: Any?]) async throws -> T {
        guard !key.contains("YOUR-KEY"), let endpoint = URL(string: "\(url)/rest/v1/rpc/\(function)") else {
            throw Failure(errorDescription: "Сервер ещё не настроен")
        }
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue(key, forHTTPHeaderField: "apikey")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONSerialization.data(withJSONObject: args.mapValues { $0 ?? NSNull() })
        let (data, response) = try await URLSession.shared.data(for: req)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            throw Failure(errorDescription: "Сервер ответил \(status): \(String(decoding: data.prefix(200), as: UTF8.self))")
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}
