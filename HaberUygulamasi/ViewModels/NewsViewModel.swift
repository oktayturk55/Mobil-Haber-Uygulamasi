import Foundation
import UserNotifications

class NewsViewModel: ObservableObject {
    @Published var articles: [Article] = []
    @Published private(set) var errorMessage: String?
    @Published private(set) var noticeMessage: String?
    @Published private(set) var isLoading = false
    @Published var bookmarkedArticles: [Article] = [] {
        didSet {
            saveBookmarks()
        }
    }
    @Published var offlineArticles: [Article] = []

    init() {
        loadBookmarks()
        loadLocalArticles()
    }

    func fetchNews(category: String = "general", countryOverride: String? = nil) {
        let country = countryOverride ?? AppSettings.country
        if countryOverride == nil {
            noticeMessage = nil
        }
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

        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                self.isLoading = false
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
                    self.articles = decodedResponse.articles
                    self.saveOfflineArticles()
                    if decodedResponse.articles.isEmpty && country != "us" {
                        self.noticeMessage = "Seçilen ülke için haber bulunamadı. ABD başlıkları gösteriliyor."
                        self.fetchNews(category: category, countryOverride: "us")
                    }
                } catch {
                    self.errorMessage = "Haber yanıtı okunamadı: \(error.localizedDescription)"
                }
            }
        }.resume()
    }

    private static func message(for code: String?, statusCode: Int, fallback: String?) -> String {
        switch code {
        case "apiKeyInvalid", "apiKeyDisabled", "apiKeyMissing": return "NewsAPI anahtarı geçersiz, devre dışı veya eksik. Xcode Scheme içindeki NEWS_API_KEY değerini kontrol edin."
        case "apiKeyExhausted", "rateLimited": return "NewsAPI kullanım sınırına ulaşıldı. Daha sonra tekrar deneyin."
        case "parameterInvalid", "parametersMissing": return "Haber isteği API tarafından kabul edilmedi: \(fallback ?? "İstek parametrelerini kontrol edin.")"
        default: return "NewsAPI hatası (HTTP \(statusCode)): \(fallback ?? "Lütfen daha sonra tekrar deneyin.")"
        }
    }

    func toggleBookmark(for article: Article) {
        if let index = bookmarkedArticles.firstIndex(of: article) {
            bookmarkedArticles.remove(at: index)
        } else {
            bookmarkedArticles.append(article)
        }
    }

    func isBookmarked(_ article: Article) -> Bool {
        bookmarkedArticles.contains(article)
    }

    func loadLocalArticles() {
        if let savedData = UserDefaults.standard.data(forKey: "offlineArticles"),
           let decoded = try? JSONDecoder().decode([Article].self, from: savedData) {
            offlineArticles = decoded
        }
    }

    private func saveOfflineArticles() {
        if let encoded = try? JSONEncoder().encode(articles) {
            UserDefaults.standard.set(encoded, forKey: "offlineArticles")
        }
    }

    private func saveBookmarks() {
        if let encoded = try? JSONEncoder().encode(bookmarkedArticles) {
            UserDefaults.standard.set(encoded, forKey: "bookmarkedArticles")
        }
    }

    private func loadBookmarks() {
        if let savedData = UserDefaults.standard.data(forKey: "bookmarkedArticles"),
           let decoded = try? JSONDecoder().decode([Article].self, from: savedData) {
            bookmarkedArticles = decoded
        }
    }

    func sendLocalNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
    }
}

private struct NewsAPIErrorResponse: Decodable {
    let code: String?
    let message: String?
}

