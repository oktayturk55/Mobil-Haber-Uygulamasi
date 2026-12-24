import SwiftUI
import Combine

@MainActor
final class NewsViewModel: ObservableObject {
    @Published private(set) var articles: [Article] = []
    @Published private(set) var errorMessage: LocalizedStringKey?
    @Published private(set) var noticeMessage: LocalizedStringKey?

    let pager = ArticlePager()
    private let defaults: UserDefaults
    private let url: URL?
    private let include: (Article) -> Bool
    private let cacheKey: String
    private var timestampKey: String { cacheKey + ".updatedAt" }
    private var needsReconnect = false
    var showsSkeleton: Bool { articles.isEmpty && active != nil }
    @Published private var active: Task<Void, Never>?
    private let fetch: @MainActor (URL) async throws -> NewsResponse

    init(category: String = "general", country: NewsCountry = .selected,
         defaults: UserDefaults = .standard,
         fetch: @escaping @MainActor (URL) async throws -> NewsResponse = NewsAPI.fetch) {
        self.defaults = defaults
        self.fetch = fetch
        include = { country.includes($0, category: category) }
        url = country.newsURL(category: category)
        cacheKey = "offlineArticles.v2.\(country.rawValue).\(category)"
        if let data = defaults.data(forKey: cacheKey),
           let saved = try? JSONDecoder().decode([Article].self, from: data) {
            articles = saved.filter(include).uniqueArticles()
            let page = defaults.object(forKey: cacheKey + ".next") as? Int
                ?? NewsResponse(articles: saved).nextPage(after: 1) ?? 0
            pager.reset(url: url, next: page > 0 ? page : nil)
        }
    }

    func load(online: Bool, force: Bool = false, now: Date = Date()) async {
        guard !Task.isCancelled else { return }
        guard online else {
            pager.reset()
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

        let resumePage = pager.next
        pager.reset()
        let task = Task {
            defer { if !Task.isCancelled { active = nil } }
            do {
                let response = try await fetch(url)
                let results = response.articles.filter(include).uniqueArticles()
                try Task.checkCancellation()
                guard !results.isEmpty else {
                    pager.reset(url: url, next: articles.isEmpty ? response.nextPage(after: 1) : resumePage)
                    noticeMessage = articles.isEmpty
                        ? "Haber bulunamadı."
                        : "Yeni haber bulunamadı. Son indirilen haberler gösteriliyor."
                    return
                }
                articles = results
                pager.reset(url: url, next: response.nextPage(after: 1))
                saveFeed(updatedAt: now)
            } catch {
                guard !Task.isCancelled else { return }
                pager.reset(url: url, next: resumePage)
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

    func loadMore() async {
        await pager.load(using: fetch) { batch in
            articles = (articles + batch.filter(include)).uniqueArticles()
            if !articles.isEmpty { noticeMessage = nil }
            if articles.count <= 100 { saveFeed() }
        }
    }

    private func saveFeed(updatedAt: Date? = nil) {
        guard let data = try? JSONEncoder().encode(articles) else { return }
        defaults.set(data, forKey: cacheKey)
        defaults.set(pager.next ?? 0, forKey: cacheKey + ".next")
        if let updatedAt { defaults.set(updatedAt, forKey: timestampKey) }
    }

    private func showConnectionMessage() {
        needsReconnect = true
        errorMessage = nil
        noticeMessage = articles.isEmpty
            ? "Bağlantı kurulamadı. Çevrimdışı gösterilecek haber yok."
            : "Bağlantı kurulamadı. Son indirilen haberler gösteriliyor."
    }
}
