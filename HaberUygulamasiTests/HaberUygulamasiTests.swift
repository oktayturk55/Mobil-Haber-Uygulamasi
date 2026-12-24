import XCTest
import SwiftUI
import Combine
@testable import HaberUygulamasi

final class HaberUygulamasiTests: XCTestCase {
    @MainActor
    func testFeedCacheRefreshAndReconnect() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var calls = 0
        let fetch: @MainActor (URL) async throws -> NewsResponse = { _ in
            calls += 1
            return NewsResponse(articles: [Article(title: "News \(calls)", description: nil, url: "https://example.com", urlToImage: nil)])
        }
        let now = Date()
        let feed = NewsViewModel(country: .turkey, defaults: defaults, fetch: fetch)
        await feed.load(online: true, now: now)
        XCTAssertEqual(feed.articles.first?.title, "News 1")
        let reopened = NewsViewModel(country: .turkey, defaults: defaults, fetch: fetch)
        await reopened.load(online: true, now: now.addingTimeInterval(899))
        XCTAssertEqual(calls, 1)
        XCTAssertEqual(reopened.articles.first?.title, "News 1")
        await reopened.load(online: true, now: now.addingTimeInterval(900))
        XCTAssertEqual(calls, 2)
        await reopened.load(online: true, force: true)
        XCTAssertEqual(calls, 3)
        await reopened.load(online: false, force: true)
        XCTAssertNotNil(reopened.noticeMessage)
        XCTAssertEqual(reopened.articles.first?.title, "News 3")
        await reopened.load(online: true)
        await reopened.load(online: true)
        XCTAssertEqual(calls, 4)
        XCTAssertEqual(reopened.articles.first?.title, "News 4")
        XCTAssertNil(reopened.noticeMessage)
        let sports = NewsViewModel(category: "sports", country: .turkey, defaults: defaults, fetch: fetch)
        let us = NewsViewModel(country: .usa, defaults: defaults, fetch: fetch)
        XCTAssertTrue(sports.articles.isEmpty)
        XCTAssertTrue(us.articles.isEmpty)
        await sports.load(online: true)
        await us.load(online: true)
        XCTAssertEqual(calls, 6)
    }

    @MainActor
    func testFeedSharesPendingRefreshAndKeepsCacheOnFailure() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var calls = 0
        let model = NewsViewModel(country: .usa, defaults: defaults) { _ in
            calls += 1
            try await Task.sleep(for: .milliseconds(50))
            if calls > 1 { throw URLError(.notConnectedToInternet) }
            return NewsResponse(articles: [Article(title: "Cached", description: nil, url: "https://example.com", urlToImage: nil)])
        }
        async let first: Void = model.load(online: true)
        async let second: Void = model.load(online: true, force: true)
        _ = await (first, second)
        XCTAssertEqual(calls, 1)
        await model.load(online: true, force: true)
        XCTAssertEqual(calls, 2)
        XCTAssertNotNil(model.noticeMessage)
        XCTAssertEqual(model.articles.first?.title, "Cached")
    }

    func testArticleModel() {
        let article = Article(title: "Başlık", description: "Açıklama", url: "https://example.com", urlToImage: nil)
        XCTAssertEqual(article.title, "Başlık")
        XCTAssertEqual(article.description, "Açıklama")
    }
}

extension HaberUygulamasiTests {
    func testCountryBookmarks() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let tr = Article(title: "Haber", description: nil, url: "https://example.com.tr/1", urlToImage: nil)
        let de = Article(title: "Nachrichten", description: nil, url: "https://example.de/2", urlToImage: nil)
        let us = Article(title: "The latest news from the United States", description: nil,
                         url: "https://example.com/3", urlToImage: nil)
        defaults.set(try JSONEncoder().encode([tr, de, us]), forKey: "bookmarkedArticles")
        func store(_ country: NewsCountry) -> BookmarkStore {
            BookmarkStore(country: country, defaults: defaults)
        }

        XCTAssertEqual(store(.turkey).bookmarkedArticles, [tr])
        XCTAssertEqual(store(.usa).bookmarkedArticles, [us])
        XCTAssertEqual(store(.germany).bookmarkedArticles, [de])
        store(.turkey).toggleBookmark(for: tr)
        XCTAssertTrue(store(.turkey).bookmarkedArticles.isEmpty)
        store(.turkey).toggleBookmark(for: tr)
        XCTAssertFalse(store(.usa).isBookmarked(tr))
        XCTAssertFalse(store(.germany).isBookmarked(tr))
        XCTAssertTrue(store(.turkey).isBookmarked(tr))
    }
}

extension HaberUygulamasiTests {
    func testArticleDetails() throws {
        let data = Data(#"{"title":"Test","source":{"name":"News"},"publishedAt":"2026-01-01T12:00:00Z","url":"https://example.com/story"}"#.utf8)
        let article = try JSONDecoder().decode(Article.self, from: data)
        XCTAssertEqual(article.source?.name, "News")
        XCTAssertNotNil(article.publicationDate)
        XCTAssertEqual(article.webURL?.host, "example.com")
        let old = try JSONDecoder().decode(Article.self, from: Data(#"{"title":"Old","url":"file:///test"}"#.utf8))
        XCTAssertNil(old.publicationDate)
        XCTAssertNil(old.webURL)
    }
}

extension HaberUygulamasiTests {
    @MainActor
    func testSearchCacheAndHistory() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let model = NewsSearch(country: .turkey, defaults: defaults)
        var count = 0
        let now = Date()
        let fetch: (URL) async throws -> NewsResponse = { url in
            count += 1
            XCTAssertEqual(url.path, "/v2/everything")
            XCTAssertTrue(url.absoluteString.contains("language=tr"))
            return NewsResponse(articles: [])
        }
        await model.search(.init(term: "ab", sort: .newest), online: true, fetch: fetch)
        XCTAssertEqual(count, 0)
        let request = NewsSearch.Request(term: "İstanbul", sort: .newest)
        for offset in [0.0, 899, 900] {
            await model.search(request, online: true, now: now.addingTimeInterval(offset), fetch: fetch)
        }
        XCTAssertEqual(count, 2)
        await model.search(.init(term: "istanbul", sort: .relevant), online: true, fetch: fetch)
        XCTAssertEqual(count, 3)
        XCTAssertEqual(model.history.count, 1)
        for i in 1...11 {
            await model.search(.init(term: "test \(i)", sort: .newest), online: true, fetch: fetch)
        }
        let reopened = NewsSearch(country: .turkey, defaults: defaults)
        XCTAssertEqual(reopened.history.count, 10)
        XCTAssertEqual(reopened.history.first, "test 11")
        XCTAssertTrue(NewsSearch(country: .usa, defaults: defaults).history.isEmpty)
        reopened.remove("test 11")
        XCTAssertEqual(reopened.history.count, 9)
        reopened.clear()
        XCTAssertTrue(NewsSearch(country: .turkey, defaults: defaults).history.isEmpty)
    }

    @MainActor
    func testOfflineSearch() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let article = Article(title: "İstanbul", description: nil, url: "https://example.com", urlToImage: nil)
        defaults.set(try JSONEncoder().encode([article, article]), forKey: "offlineArticles.v2.tr.sports")
        let model = NewsSearch(country: .turkey, defaults: defaults)
        await model.search(.init(term: "istanbul", sort: .relevant), online: false) { _ in
            XCTFail("Unexpected network request")
            return NewsResponse(articles: [])
        }
        guard case .results(let items, true) = model.state else { return XCTFail() }
        XCTAssertEqual(items, [article])
    }
}

extension HaberUygulamasiTests {
    func testCountrySearchFilters() throws {
        for (country, language, domain) in [(NewsCountry.turkey, "tr", "aa.com.tr"),
                                            (.usa, "en", "apnews.com"), (.germany, "de", "zeit.de")] {
            let url = try XCTUnwrap(country.searchURL(query: "C++ & Köln", sort: .relevant))
            let items = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
            func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
            XCTAssertEqual(value("q"), "C++ & Köln")
            XCTAssertEqual(value("language"), language)
            XCTAssertEqual(value("sortBy"), "relevancy")
            XCTAssertEqual(value("searchIn"), "title,description")
            XCTAssertTrue(value("domains")?.contains(domain) == true)
        }
    }
}

extension HaberUygulamasiTests {
    @MainActor
    func testVisibleFeedReloadsOnNetworkChange() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let network = NetworkMonitor(startMonitoring: false)
        var calls = 0
        let model = NewsViewModel(country: .turkey, defaults: defaults) { _ in
            calls += 1
            return NewsResponse(articles: [Article(title: "Feed \(calls)", description: nil, url: "https://example.com", urlToImage: nil)])
        }
        await model.load(online: true)
        let offline = expectation(description: "Çevrimdışı uyarısı")
        let refreshed = expectation(description: "Bağlantı sonrası güncel haber")
        let notices = model.$noticeMessage.compactMap { $0 }.first().sink { _ in offline.fulfill() }
        let articles = model.$articles.dropFirst().first().sink { _ in refreshed.fulfill() }
        defer { notices.cancel(); articles.cancel() }

        network.isConnected = false
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        let content = ScrollView { Text("Test") }.modifier(NewsRefresh(model: model, network: network))
        window.rootViewController = UIHostingController(rootView: content)
        window.isHidden = false
        defer { window.isHidden = true }
        await fulfillment(of: [offline], timeout: 3)
        XCTAssertEqual(calls, 1)
        network.isConnected = true
        await fulfillment(of: [refreshed], timeout: 3)
        XCTAssertEqual(calls, 2)
        XCTAssertEqual(model.articles.first?.title, "Feed 2")
        XCTAssertNil(model.noticeMessage)
    }
}
