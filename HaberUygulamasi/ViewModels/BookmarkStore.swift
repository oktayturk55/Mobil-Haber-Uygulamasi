import Combine
import Foundation
import UserNotifications

final class BookmarkStore: ObservableObject {
    @Published private(set) var bookmarkedArticles: [Article] = [] {
        didSet { saveBookmarks() }
    }

    init() {
        loadBookmarks()
    }

    func toggleBookmark(for article: Article) {
        if let index = bookmarkedArticles.firstIndex(of: article) {
            bookmarkedArticles.remove(at: index)
        } else {
            bookmarkedArticles.append(article)
            let language = NewsCountry.selected.locale.identifier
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
            UserDefaults.standard.set(encoded, forKey: "bookmarkedArticles")
        }
    }

    private func loadBookmarks() {
        if let savedData = UserDefaults.standard.data(forKey: "bookmarkedArticles"),
           let decoded = try? JSONDecoder().decode([Article].self, from: savedData) {
            bookmarkedArticles = decoded
        }
    }

    private func sendLocalNotification(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request)
    }
}
