import Foundation

struct Article: Identifiable, Codable, Equatable {
    var id: String {
        guard var parts = URLComponents(string: url), let host = parts.host else { return url }
        parts.host = host.lowercased()
        parts.fragment = nil
        if let items = parts.queryItems {
            let kept = items.filter {
                let name = $0.name.lowercased()
                return !name.hasPrefix("utm_") && !["fbclid", "gclid"].contains(name)
            }
            parts.queryItems = kept.isEmpty ? nil : kept
        }
        return parts.string ?? url
    }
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
        return lhs.id == rhs.id
    }
}

struct NewsResponse: Codable {
    static let pageSize = 20
    let articles: [Article]
    var totalResults: Int?

    func nextPage(after page: Int) -> Int? {
        guard !articles.isEmpty else { return nil }
        if let totalResults { return page * Self.pageSize < totalResults ? page + 1 : nil }
        return articles.count == Self.pageSize ? page + 1 : nil
    }
}

extension Array where Element == Article {
    func uniqueArticles() -> [Article] {
        var seen = Set<String>()
        return filter { seen.insert($0.id).inserted }
    }
}
