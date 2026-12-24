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
