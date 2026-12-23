import Foundation
import Combine

class NewsViewModel: ObservableObject {
    @Published var articles: [Article] = []
    @Published private(set) var errorMessage: String?
    @Published private(set) var noticeMessage: String?
    @Published private(set) var isLoading = false

    private var requestID = UUID()
    private var activeRequest: URLSessionDataTask?

    func fetchNews(category: String = "general") {
        requestID = UUID()
        activeRequest?.cancel()
        let country = AppSettings.country
        let cacheKey = "offlineArticles.\(country).\(category)"
        let defaults = UserDefaults.standard
        // Older versions saved only one unlabelled feed.
        let legacy = category == "general" ? defaults.data(forKey: "offlineArticles") : nil
        let data = defaults.data(forKey: cacheKey) ?? legacy
        articles = data.flatMap { try? JSONDecoder().decode([Article].self, from: $0) } ?? []
        noticeMessage = nil
        errorMessage = nil
        isLoading = false
        guard NetworkMonitor.shared.isConnected else {
            showConnectionMessage()
            return
        }
        requestNews(category: category, country: country, cacheKey: cacheKey)
    }

    private func showConnectionMessage() {
        noticeMessage = articles.isEmpty
            ? "Bağlantı kurulamadı. Çevrimdışı gösterilecek haber yok."
            : "Bağlantı kurulamadı. Son indirilen haberler gösteriliyor."
    }

    private func requestNews(category: String, country: String, cacheKey: String, fallback: Bool = false) {
        guard let apiKey = ProcessInfo.processInfo.environment["NEWS_API_KEY"], !apiKey.isEmpty else {
            errorMessage = "NewsAPI anahtarı ayarlanmamış. Xcode Scheme ayarlarında NEWS_API_KEY ortam değişkenini ekleyin."
            return
        }

        var components = URLComponents(string: "https://newsapi.org/v2/top-headlines")!
        components.queryItems = [
            URLQueryItem(name: "country", value: country),
            URLQueryItem(name: "category", value: category)
        ]
        guard let url = components.url else {
            errorMessage = "Haber isteği hazırlanamadı."
            return
        }

        var request = URLRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "X-Api-Key")
        isLoading = true
        errorMessage = nil

        let id = requestID
        activeRequest = URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                guard self.requestID == id else { return }
                self.activeRequest = nil
                self.isLoading = false
                if let code = (error as? URLError)?.code,
                   [.notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed].contains(code) {
                    self.showConnectionMessage()
                    return
                }
                if let error {
                    self.errorMessage = "Haberler yüklenemedi: \(error.localizedDescription)"
                    return
                }
                guard let data, let httpResponse = response as? HTTPURLResponse else {
                    self.errorMessage = "Sunucudan geçerli bir yanıt alınamadı."
                    return
                }
                guard (200...299).contains(httpResponse.statusCode) else {
                    let apiError = try? JSONDecoder().decode(NewsAPIErrorResponse.self, from: data)
                    self.errorMessage = Self.message(for: apiError?.code, statusCode: httpResponse.statusCode, fallback: apiError?.message)
                    return
                }
                do {
                    let decodedResponse = try JSONDecoder().decode(NewsResponse.self, from: data)
                    let results = decodedResponse.articles
                    if results.isEmpty && country != "us" {
                        self.requestNews(category: category, country: "us", cacheKey: cacheKey, fallback: true)
                        return
                    }
                    guard !results.isEmpty else {
                        self.noticeMessage = self.articles.isEmpty
                            ? "Haber bulunamadı."
                            : "Yeni haber bulunamadı. Son indirilen haberler gösteriliyor."
                        return
                    }
                    self.articles = results
                    if fallback {
                        self.noticeMessage = "Seçilen ülke için haber bulunamadı. ABD başlıkları gösteriliyor."
                    }
                    if let encoded = try? JSONEncoder().encode(results) {
                        UserDefaults.standard.set(encoded, forKey: cacheKey)
                    }
                } catch {
                    self.errorMessage = "Haber yanıtı okunamadı: \(error.localizedDescription)"
                }
            }
        }
        activeRequest?.resume()
    }

    private static func message(for code: String?, statusCode: Int, fallback: String?) -> String {
        switch code {
        case "apiKeyInvalid", "apiKeyDisabled", "apiKeyMissing": return "NewsAPI anahtarı geçersiz, devre dışı veya eksik. Xcode Scheme içindeki NEWS_API_KEY değerini kontrol edin."
        case "apiKeyExhausted", "rateLimited": return "NewsAPI kullanım sınırına ulaşıldı. Daha sonra tekrar deneyin."
        case "parameterInvalid", "parametersMissing": return "Haber isteği API tarafından kabul edilmedi: \(fallback ?? "İstek parametrelerini kontrol edin.")"
        default: return "NewsAPI hatası (HTTP \(statusCode)): \(fallback ?? "Lütfen daha sonra tekrar deneyin.")"
        }
    }

}

private struct NewsAPIErrorResponse: Decodable {
    let code: String?
    let message: String?
}

