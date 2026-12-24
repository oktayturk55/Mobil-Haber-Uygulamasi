import SwiftUI
import Combine

enum SearchSort: String, Codable {
    case newest = "publishedAt"
    case relevant = "relevancy"
}

@MainActor
final class NewsSearch: ObservableObject {
    let pager = ArticlePager()

    struct Request: Equatable {
        let term: String
        let sort: SearchSort
    }

    private struct Entry: Codable {
        let term: String
        let sort: SearchSort
        let date: Date
        let articles: [Article]
        var next: Int?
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
                now: Date = Date(), fetch: (URL) async throws -> NewsResponse = NewsAPI.fetch) async {
        guard !Task.isCancelled else { return }
        pager.reset()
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
            let page = hit.next ?? NewsResponse(articles: hit.articles).nextPage(after: 1) ?? 0
            pager.reset(url: country.searchURL(query: term, sort: request.sort), next: page > 0 ? page : nil)
            state = .results(hit.articles.uniqueArticles(), offline: false)
            return
        }
        guard let url = country.searchURL(query: term, sort: request.sort) else {
            state = .failed("Haber isteği hazırlanamadı.")
            return
        }
        state = .loading
        do {
            let response = try await fetch(url)
            let articles = response.articles.uniqueArticles()
            try Task.checkCancellation()
            pager.reset(url: url, next: response.nextPage(after: 1))
            let entry = Entry(term: key, sort: request.sort, date: now, articles: articles, next: pager.next ?? 0)
            cache = cache.filter { !matches($0) } + [entry]
            state = .results(articles, offline: false)
        } catch {
            guard !Task.isCancelled else { return }
            if let failure = error as? NewsAPI.Failure {
                state = .failed(failure.message)
            } else if error is URLError {
                offlineResults(key, sort: request.sort)
            } else {
                state = .failed("Haber yanıtı okunamadı.")
            }
        }
    }

    func loadMore() async {
        await pager.load(using: NewsAPI.fetch) { batch in
            if case .results(let current, false) = state {
                state = .results((current + batch).uniqueArticles(), offline: false)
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
                && seen.insert($0.id).inserted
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
}
