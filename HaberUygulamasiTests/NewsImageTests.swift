import XCTest
import UIKit
@testable import HaberUygulamasi

final class NewsImageTests: XCTestCase {
    private let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    private let url = URL(string: "https://example.com/photo.jpg")!

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
        super.tearDown()
    }

    private func photo() -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 30, height: 20)).pngData { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 30, height: 20))
        }
    }

    func testOfflineImageAfterReopeningAndEviction() async throws {
        let data = photo()
        let cache = NewsImageCache(directory: directory, capacity: data.count) { _ in data }
        let saved = await cache.image(for: url, online: true)
        XCTAssertNotNil(saved)
        let reopened = NewsImageCache(directory: directory) { _ in
            XCTFail("Unexpected network request")
            return Data()
        }
        let disk = await reopened.image(for: url, online: false)
        XCTAssertNotNil(disk)
        let second = url.appendingPathExtension("png")
        let missing = await reopened.image(for: second, online: false)
        XCTAssertNil(missing)
        let original = try XCTUnwrap(FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil).first)
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -60)],
                                              ofItemAtPath: original.path)
        _ = await cache.image(for: second, online: true)
        let files = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        XCTAssertEqual(files.count, 1)
        let latest = await reopened.image(for: second, online: false)
        XCTAssertNotNil(latest)
    }

    func testInvalidImageIsNotCachedAndCanBeRetried() async throws {
        let bad = NewsImageCache(directory: directory) { _ in Data("bad image".utf8) }
        let result = await bad.image(for: url, online: true)
        XCTAssertNil(result)
        let data = photo()
        let retry = NewsImageCache(directory: directory) { _ in data }
        let offline = await retry.image(for: url, online: false)
        XCTAssertNil(offline)
        let recovered = await retry.image(for: url, online: true)
        XCTAssertNotNil(recovered)
    }

    func testSharedDownload() async {
        actor Counter {
            var value = 0
            func increment() { value += 1 }
        }
        let counter = Counter()
        let data = photo()
        let cache = NewsImageCache(directory: directory) { _ in
            await counter.increment()
            try await Task.sleep(for: .milliseconds(25))
            return data
        }
        async let first = cache.image(for: url, online: true)
        async let second = cache.image(for: url, online: true)
        _ = await (first, second)
        let count = await counter.value
        XCTAssertEqual(count, 1)
    }

    @MainActor
    func testSkeletonOnlyDuringEmptyFeedLoad() async throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var states: [Bool] = []
        weak var observed: NewsViewModel?
        let model = NewsViewModel(defaults: defaults) { _ in
            states.append(observed?.showsSkeleton ?? false)
            return NewsResponse(articles: [Article(title: "Test", description: nil, url: "https://example.com", urlToImage: nil)])
        }
        observed = model
        await model.load(online: true)
        XCTAssertFalse(model.showsSkeleton)
        await model.load(online: true, force: true)
        XCTAssertEqual(states, [true, false])
        let empty = NewsViewModel(category: "sports", defaults: defaults) { _ in
            throw URLError(.notConnectedToInternet)
        }
        await empty.load(online: true)
        XCTAssertFalse(empty.showsSkeleton)
        XCTAssertNotNil(empty.noticeMessage)
    }
}
