import SwiftUI

enum NewsAPI {
    struct Failure: Error {
        let message: LocalizedStringKey
        var endOfResults = false
    }

    static func fetch(_ url: URL) async throws -> NewsResponse {
        guard let key = ProcessInfo.processInfo.environment["NEWS_API_KEY"], !key.isEmpty else {
            throw Failure(message: "NewsAPI anahtarı ayarlanmamış.")
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.setValue(key, forHTTPHeaderField: "X-Api-Key")
        let (data, response) = try await URLSession.shared.data(for: request)
        return try decode(data: data, response: response)
    }

    static func decode(data: Data, response: URLResponse) throws -> NewsResponse {
        guard let http = response as? HTTPURLResponse else {
            throw Failure(message: "Sunucudan geçerli bir yanıt alınamadı.")
        }
        guard (200...299).contains(http.statusCode) else {
            let code = try? JSONDecoder().decode(NewsAPIErrorResponse.self, from: data).code
            throw Failure(message: message(for: code, statusCode: http.statusCode),
                          endOfResults: code == "maximumResultsReached")
        }
        return try JSONDecoder().decode(NewsResponse.self, from: data)
    }

    static func message(for code: String?, statusCode: Int) -> LocalizedStringKey {
        switch code {
        case "apiKeyInvalid", "apiKeyDisabled", "apiKeyMissing": return "NewsAPI anahtarı geçersiz, devre dışı veya eksik."
        case "apiKeyExhausted", "rateLimited": return "NewsAPI kullanım sınırına ulaşıldı. Daha sonra tekrar deneyin."
        case "parameterInvalid", "parametersMissing": return "Haber isteği API tarafından kabul edilmedi."
        default: return "NewsAPI hatası (HTTP \(statusCode)). Lütfen daha sonra tekrar deneyin."
        }
    }

}

private struct NewsAPIErrorResponse: Decodable {
    let code: String?
}
