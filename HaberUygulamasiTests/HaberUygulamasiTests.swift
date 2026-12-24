import XCTest
@testable import HaberUygulamasi

final class HaberUygulamasiTests: XCTestCase {
    var viewModel: NewsViewModel!

    override func setUpWithError() throws {
        viewModel = NewsViewModel()
    }

    override func tearDownWithError() throws {
        viewModel = nil
    }

    func testFetchNewsReturnsArticles() {
        let expectation = XCTestExpectation(description: "Haberler başarıyla çekilmeli")

        viewModel.fetchNews(category: "technology")

        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            XCTAssertGreaterThan(self.viewModel.articles.count, 0, "Haber sayısı 0'dan büyük olmalı")
            expectation.fulfill()
        }

        wait(for: [expectation], timeout: 5.0)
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
        let fetch: (URL) async throws -> [Article] = { url in
            count += 1
            XCTAssertEqual(url.path, "/v2/everything")
            XCTAssertTrue(url.absoluteString.contains("language=tr"))
            return []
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
            return []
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
