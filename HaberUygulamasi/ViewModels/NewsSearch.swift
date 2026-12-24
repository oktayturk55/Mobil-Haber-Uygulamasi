import SwiftUI
import Combine

enum SearchSort: String, Codable {
    case newest = "publishedAt"
    case relevant = "relevancy"
}

@MainActor
final class NewsSearch: ObservableObject {
    struct Request: Equatable {
        let term: String
        let sort: SearchSort
    }

    private struct Entry: Codable {
        let term: String
        let sort: SearchSort
        let date: Date
        let articles: [Article]
    }

    enum State {
        case idle, loading, failed(LocalizedStringKey)
        case results([Article], offline: Bool)
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var history: [String]
    private let country: NewsCountry
    private let defaults: UserDefaults
    private var historyKey: String { "search.history." + country.rawValue }
    private var cacheKey: String { "search.cache." + country.rawValue }
    private var cache: [Entry] {
        didSet { defaults.set(try? JSONEncoder().encode(cache), forKey: cacheKey) }
    }

    init(country: NewsCountry = .selected, defaults: UserDefaults = .standard) {
        self.country = country
        self.defaults = defaults
        history = defaults.stringArray(forKey: "search.history." + country.rawValue) ?? []
        cache = defaults.data(forKey: "search.cache." + country.rawValue)
            .flatMap { try? JSONDecoder().decode([Entry].self, from: $0) } ?? []
    }

    private func normalized(_ term: String) -> String {
        term.lowercased(with: country.locale)
    }

    private func updateHistory(_ terms: [String]) {
        history = Array(terms.prefix(10))
        defaults.set(history, forKey: historyKey)
        cache.removeAll { entry in !history.contains { normalized($0) == entry.term } }
    }

    func remove(_ term: String) { updateHistory(history.filter { $0 != term }) }
    func clear() { updateHistory([]) }

    func search(_ request: Request, online: Bool = NetworkMonitor.shared.isConnected,
                now: Date = Date(), fetch: (URL) async throws -> [Article] = NewsSearch.fetch) async {
        guard !Task.isCancelled else { return }
        let term = request.term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (3...500).contains(term.count) else {
            state = .failed("3 ile 500 karakter arasında bir arama girin.")
            return
        }

        let key = normalized(term)
        updateHistory([term] + history.filter { normalized($0) != key })
        let matches: (Entry) -> Bool = { $0.term == key && $0.sort == request.sort }
        guard online else { offlineResults(key, sort: request.sort); return }
        if let hit = cache.first(where: matches), (0..<900).contains(now.timeIntervalSince(hit.date)) {
            state = .results(hit.articles, offline: false)
            return
        }
        guard let url = country.searchURL(query: term, sort: request.sort) else {
            state = .failed("Haber isteği hazırlanamadı.")
            return
        }
        state = .loading
        do {
            let articles = try await fetch(url)
            try Task.checkCancellation()
            let entry = Entry(term: key, sort: request.sort, date: now, articles: articles)
            cache = cache.filter { !matches($0) } + [entry]
            state = .results(articles, offline: false)
        } catch {
            guard !Task.isCancelled else { return }
            if let failure = error as? Failure {
                state = .failed(failure.message)
            } else if error is URLError {
                offlineResults(key, sort: request.sort)
            } else {
                state = .failed("Haber yanıtı okunamadı.")
            }
        }
    }

    private func offlineResults(_ key: String, sort: SearchSort) {
        var articles = cache.reversed().flatMap(\.articles)
        for category in ["general", "technology", "sports", "business"] {
            let storageKey = "offlineArticles.v2.\(country.rawValue).\(category)"
            if let data = defaults.data(forKey: storageKey),
               let feed = try? JSONDecoder().decode([Article].self, from: data) {
                articles.append(contentsOf: feed)
            }
        }
        var seen = Set<String>()
        let results = articles.filter {
            normalized($0.title + " " + ($0.description ?? "")).contains(key)
                && seen.insert($0.url).inserted
        }.sorted {
            if sort == .relevant {
                let a = normalized($0.title).contains(key)
                let b = normalized($1.title).contains(key)
                if a != b { return a }
            }
            return ($0.publishedAt ?? "") > ($1.publishedAt ?? "")
        }
        state = .results(results, offline: true)
    }

    private struct Failure: Error {
        let message: LocalizedStringKey
    }

    nonisolated private static func fetch(_ url: URL) async throws -> [Article] {
        guard let key = ProcessInfo.processInfo.environment["NEWS_API_KEY"], !key.isEmpty else {
            throw Failure(message: "NewsAPI anahtarı ayarlanmamış.")
        }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.setValue(key, forHTTPHeaderField: "X-Api-Key")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw Failure(message: "Sunucudan geçerli bir yanıt alınamadı.")
        }
        guard (200...299).contains(http.statusCode) else {
            let code = try? JSONDecoder().decode(NewsAPIErrorResponse.self, from: data).code
            throw Failure(message: NewsViewModel.message(for: code, statusCode: http.statusCode))
        }
        return try JSONDecoder().decode(NewsResponse.self, from: data).articles
    }
}
