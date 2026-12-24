import Foundation

struct Article: Identifiable, Codable, Equatable {
    let uuid = UUID()
    var id: UUID { uuid }
    let title: String
    let description: String?
    let url: String
    let urlToImage: String?

    struct Source: Codable {
        let name: String?
    }

    var source: Source?
    var publishedAt: String?

    var webURL: URL? {
        guard let link = URL(string: url), let scheme = link.scheme?.lowercased(),
              ["http", "https"].contains(scheme), let host = link.host, !host.isEmpty else { return nil }
        return link
    }

    var publicationDate: Date? {
        guard let publishedAt else { return nil }
        return (try? Date(publishedAt, strategy: .iso8601))
            ?? (try? Date(publishedAt, strategy: .iso8601.time(includingFractionalSeconds: true)))
    }

    static func == (lhs: Article, rhs: Article) -> Bool {
        return lhs.url == rhs.url
    }
}

struct NewsResponse: Codable {
    let articles: [Article]
}
