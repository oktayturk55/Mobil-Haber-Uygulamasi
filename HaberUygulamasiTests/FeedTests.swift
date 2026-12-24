import SwiftUI
import XCTest
import UserNotifications
@testable import HaberUygulamasi

final class FeedTests: XCTestCase {
    private func article(_ path: String) -> Article {
        Article(title: "Test", description: nil, url: "https://example.com/" + path, urlToImage: nil)
    }

    func testStableIdentityAndDistinctArticleParameters() throws {
        let first = article("news?id=1&utm_source=mail#comments")
        let restored = try JSONDecoder().decode(Article.self, from: JSONEncoder().encode(first))
        XCTAssertEqual(restored.id, first.id)
        XCTAssertEqual(first, article("news?id=1"))
        XCTAssertEqual([first, restored, article("news?id=2")].uniqueArticles().count, 2)
    }

    func testSectionConflicts() {
        XCTAssertFalse(NewsCountry.turkey.includes(article("magazin/galatasaray"), category: "sports"))
        XCTAssertFalse(NewsCountry.germany.includes(article("sport/aktien"), category: "business"))
        XCTAssertTrue(NewsCountry.germany.includes(article("wirtschaft/zinsen"), category: "business"))
        XCTAssertTrue(NewsCountry.turkey.includes(article("ekonomi/borsa"), category: "business"))
        XCTAssertTrue(NewsCountry.turkey.includes(article("spor/futbol"), category: "general"))
    }

    func testAPIErrors() throws {
        let url = try XCTUnwrap(URL(string: "https://example.com"))
        for (status, code) in [(401, "apiKeyInvalid"), (429, "rateLimited"), (426, "maximumResultsReached")] {
            let response = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil))
            let data = try JSONSerialization.data(withJSONObject: ["code": code])
            XCTAssertThrowsError(try NewsAPI.decode(data: data, response: response)) { error in
                XCTAssertEqual((error as? NewsAPI.Failure)?.endOfResults, status == 426)
            }
        }
        let ok = try XCTUnwrap(HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil))
        XCTAssertThrowsError(try NewsAPI.decode(data: Data(), response: ok))
    }

    func testPermissionStates() {
        XCTAssertFalse(BookmarkNotifications.allowed(.notDetermined))
        XCTAssertFalse(BookmarkNotifications.allowed(.denied))
        XCTAssertTrue(BookmarkNotifications.allowed(.authorized))
        XCTAssertTrue(BookmarkNotifications.allowed(.provisional))
    }

    @MainActor
    func testPaginationRetryAndLastPage() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var pages: [String] = []
        let model = NewsViewModel(country: .usa, defaults: defaults) { url in
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems
            pages.append(items?.first { $0.name == "page" }?.value ?? "1")
            if pages.count == 1 {
                return NewsResponse(articles: (1...20).map { self.article(String($0)) }, totalResults: 22)
            }
            if pages.count == 2 { throw URLError(.timedOut) }
            return NewsResponse(articles: [self.article("20?utm_campaign=news"), self.article("21")], totalResults: 22)
        }
        await model.load(online: true)
        await model.loadMore()
        XCTAssertNotNil(model.pager.error)
        XCTAssertEqual(model.articles.count, 20)
        await model.loadMore()
        await model.loadMore()
        XCTAssertNil(model.pager.next)
        XCTAssertEqual(model.articles.count, 21)
        XCTAssertEqual(pages, ["1", "2", "2"])
    }

    @MainActor
    func testStaleSearchPageIgnored() async throws {
        let pager = ArticlePager()
        let url = try XCTUnwrap(NewsCountry.germany.searchURL(query: "C++", sort: .relevant))
        pager.reset(url: url, next: 2)
        await pager.load(using: { request in
            XCTAssertTrue(request.absoluteString.contains("C%2B%2B"))
            XCTAssertTrue(request.absoluteString.contains("page=2"))
            pager.reset()
            return NewsResponse(articles: [self.article("old")])
        }, append: { _ in XCTFail("Stale response") })
        XCTAssertNil(pager.next)
        XCTAssertFalse(pager.loading)
    }
}


private struct ScrollTestView: View {
    @ObservedObject var model: NewsViewModel
    @Binding var scroll: Bool

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack {
                        NewsList(articles: model.articles, pager: model.pager, loadMore: model.loadMore)
                        Color.clear.frame(height: 1).id("bottom")
                    }
                }
                .onChange(of: scroll) { _, _ in proxy.scrollTo("bottom", anchor: .bottom) }
            }
        }
    }
}

extension FeedTests {
    @MainActor
    func testScrollLoadsSecondPageOnlyAtBottom() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let loaded = expectation(description: "Second page")
        var calls = 0
        let model = NewsViewModel(country: .usa, defaults: defaults) { _ in
            calls += 1
            if calls == 1 {
                return NewsResponse(articles: (1...20).map { self.article(String($0)) }, totalResults: 21)
            }
            loaded.fulfill()
            return NewsResponse(articles: [self.article("21")], totalResults: 21)
        }
        await model.load(online: true)
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        let host = UIHostingController(rootView: ScrollTestView(model: model, scroll: .constant(false)))
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        try await Task.sleep(for: .milliseconds(400))
        XCTAssertEqual(calls, 1)
        host.rootView = ScrollTestView(model: model, scroll: .constant(true))
        await fulfillment(of: [loaded], timeout: 4)
        XCTAssertEqual(model.articles.count, 21)
        XCTAssertNil(model.pager.next)
    }
}
