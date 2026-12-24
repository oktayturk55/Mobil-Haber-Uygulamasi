import Combine
import Foundation
import NaturalLanguage
import UserNotifications

final class BookmarkStore: ObservableObject {
    @Published private(set) var bookmarkedArticles: [Article] = [] {
        didSet { saveBookmarks() }
    }

    private let country: NewsCountry
    private let defaults: UserDefaults
    private var storageKey: String { "bookmarkedArticles.\(country.rawValue)" }

    init(country: NewsCountry, defaults: UserDefaults = .standard) {
        self.country = country
        self.defaults = defaults
        loadBookmarks()
    }

    func toggleBookmark(for article: Article) {
        if let index = bookmarkedArticles.firstIndex(of: article) {
            bookmarkedArticles.remove(at: index)
        } else {
            bookmarkedArticles.append(article)
            guard defaults.bool(forKey: BookmarkNotifications.preferenceKey) else { return }
            let language = country.locale.identifier
            let bundle = Bundle.main.url(forResource: language, withExtension: "lproj")
                .flatMap { Bundle(url: $0) } ?? .main
            let title = String(localized: "Favoriye Eklendi", bundle: bundle)
            sendLocalNotification(title: title, body: article.title)
        }
    }

    func isBookmarked(_ article: Article) -> Bool {
        bookmarkedArticles.contains(article)
    }

    private func saveBookmarks() {
        if let encoded = try? JSONEncoder().encode(bookmarkedArticles) {
            defaults.set(encoded, forKey: storageKey)
        }
    }

    private func loadBookmarks() {
        let decoder = JSONDecoder()
        if let data = defaults.data(forKey: storageKey) {
            bookmarkedArticles = (try? decoder.decode([Article].self, from: data))?.uniqueArticles() ?? []
            return
        }

        // Migrate the old shared list once per country, including empty lists.
        guard let data = defaults.data(forKey: "bookmarkedArticles"),
              let legacy = try? decoder.decode([Article].self, from: data) else { return }
        bookmarkedArticles = legacy.filter { Self.legacyCountry(for: $0) == country }.uniqueArticles()
    }

    private static func legacyCountry(for article: Article) -> NewsCountry {
        let host = URL(string: article.url)?.host?.lowercased() ?? ""
        if host.hasSuffix(".tr") || host == "haberturk.com" || host.hasSuffix(".haberturk.com") {
            return .turkey
        }
        if host.hasSuffix(".de") { return .germany }
        let text = [article.title, article.description].compactMap { $0 }.joined(separator: " ")
        switch NLLanguageRecognizer.dominantLanguage(for: text) {
        case .turkish: return .turkey
        case .german: return .germany
        default: return .usa
        }
    }

    private func sendLocalNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: BookmarkNotifications.requestID, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
    }
}
