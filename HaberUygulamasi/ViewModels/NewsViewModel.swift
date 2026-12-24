import SwiftUI
import Combine

@MainActor
final class NewsViewModel: ObservableObject {
    @Published private(set) var articles: [Article] = []
    @Published private(set) var errorMessage: LocalizedStringKey?
    @Published private(set) var noticeMessage: LocalizedStringKey?

    private let defaults: UserDefaults
    private let url: URL?
    private let cacheKey: String
    private var timestampKey: String { cacheKey + ".updatedAt" }
    private var needsReconnect = false
    var showsSkeleton: Bool { articles.isEmpty && active != nil }
    @Published private var active: Task<Void, Never>?
    private let fetch: @MainActor (URL) async throws -> [Article]

    init(category: String = "general", country: NewsCountry = .selected,
         defaults: UserDefaults = .standard,
         fetch: @escaping @MainActor (URL) async throws -> [Article] = NewsAPI.fetch) {
        self.defaults = defaults
        self.fetch = fetch
        url = country.newsURL(category: category)
        cacheKey = "offlineArticles.v2.\(country.rawValue).\(category)"
        if let data = defaults.data(forKey: cacheKey),
           let saved = try? JSONDecoder().decode([Article].self, from: data) {
            articles = saved
        }
    }

    func load(online: Bool, force: Bool = false, now: Date = Date()) async {
        guard !Task.isCancelled else { return }
        guard online else {
            active?.cancel()
            active = nil
            showConnectionMessage()
            return
        }
        if let active {
            await active.value
            return
        }

        errorMessage = nil
        noticeMessage = nil
        if !force, !needsReconnect, !articles.isEmpty,
           let timestamp = defaults.object(forKey: timestampKey) as? Date,
           (0..<900).contains(now.timeIntervalSince(timestamp)) {
            return
        }

        needsReconnect = false
        guard let url else {
            errorMessage = "Haber isteği hazırlanamadı."
            return
        }

        let task = Task {
            defer { if !Task.isCancelled { active = nil } }
            do {
                let results = try await fetch(url)
                try Task.checkCancellation()
                guard !results.isEmpty else {
                    noticeMessage = articles.isEmpty
                        ? "Haber bulunamadı."
                        : "Yeni haber bulunamadı. Son indirilen haberler gösteriliyor."
                    return
                }
                articles = results
                if let data = try? JSONEncoder().encode(results) {
                    defaults.set(data, forKey: cacheKey)
                    defaults.set(now, forKey: timestampKey)
                }
            } catch {
                guard !Task.isCancelled else { return }
                if let failure = error as? NewsAPI.Failure {
                    errorMessage = failure.message
                } else if let networkError = error as? URLError,
                          [.notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost,
                           .cannotConnectToHost, .dnsLookupFailed].contains(networkError.code) {
                    showConnectionMessage()
                } else if error is DecodingError {
                    errorMessage = "Haber yanıtı okunamadı."
                } else {
                    errorMessage = "Haberler yüklenemedi. Lütfen tekrar deneyin."
                }
            }
        }
        active = task
        await task.value
    }

    private func showConnectionMessage() {
        needsReconnect = true
        errorMessage = nil
        noticeMessage = articles.isEmpty
            ? "Bağlantı kurulamadı. Çevrimdışı gösterilecek haber yok."
            : "Bağlantı kurulamadı. Son indirilen haberler gösteriliyor."
    }
}
