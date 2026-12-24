import Foundation

enum NewsCountry: String, CaseIterable {
    case turkey = "tr"
    case usa = "us"
    case germany = "de"

    static let preferenceKey = "selectedCountry"

    static var selected: NewsCountry {
        NewsCountry(rawValue: UserDefaults.standard.string(forKey: preferenceKey) ?? "") ?? .turkey
    }

    var locale: Locale {
        Locale(identifier: self == .usa ? "en" : rawValue)
    }

    var label: String {
        switch self {
        case .turkey: return "Türkiye · Türkçe"
        case .usa: return "Amerika · İngilizce"
        case .germany: return "Almanya · Almanca"
        }
    }

    private var domains: String {
        switch self {
        case .turkey: return "aa.com.tr,ntv.com.tr,hurriyet.com.tr,haberturk.com,sozcu.com.tr,trthaber.com,milliyet.com.tr"
        case .germany: return "tagesschau.de,spiegel.de,zeit.de,welt.de"
        case .usa: return "apnews.com,cnn.com,nytimes.com,usatoday.com,cnbc.com,npr.org,abcnews.go.com,nbcnews.com,cbsnews.com,foxnews.com"
        }
    }

    func searchURL(query: String, sort: SearchSort) -> URL? {
        var components = URLComponents(string: "https://newsapi.org/v2/everything")
        components?.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "searchIn", value: "title,description"),
            URLQueryItem(name: "domains", value: domains),
            URLQueryItem(name: "language", value: locale.identifier),
            URLQueryItem(name: "sortBy", value: sort.rawValue),
            URLQueryItem(name: "pageSize", value: String(NewsResponse.pageSize))
        ]
        let encoded = components?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        components?.percentEncodedQuery = encoded
        return components?.url
    }

    func newsURL(category: String) -> URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "newsapi.org"
        switch self {
        case .usa:
            components.path = "/v2/top-headlines"
            components.queryItems = [
                URLQueryItem(name: "country", value: rawValue),
                URLQueryItem(name: "category", value: category),
                URLQueryItem(name: "pageSize", value: String(NewsResponse.pageSize))
            ]
        case .turkey, .germany:
            // Everything supports publisher and language filters, but no category parameter.
            components.path = "/v2/everything"
            var items = [
                URLQueryItem(name: "domains", value: domains),
                URLQueryItem(name: "language", value: rawValue),
                URLQueryItem(name: "sortBy", value: "publishedAt"),
                URLQueryItem(name: "pageSize", value: String(NewsResponse.pageSize))
            ]
            if let keywords = keywords(for: category) {
                items.append(URLQueryItem(name: "q", value: keywords))
                items.append(URLQueryItem(name: "searchIn", value: "title"))
            }
            components.queryItems = items
        }
        return components.url
    }

    // Explicit publisher sections take precedence over ambiguous words in a headline.
    func includes(_ article: Article, category: String) -> Bool {
        guard self != .usa, category != "general",
              let section = article.webURL?.pathComponents.dropFirst().first?.lowercased()
        else { return true }
        switch section {
        case "spor", "sport", "sports", "fussball", "futbol", "basketbol":
            return category == "sports"
        case "teknoloji", "technologie", "technik", "netzwelt", "digital", "wissen-technik":
            return category == "technology"
        case "ekonomi", "finans", "wirtschaft", "boerse", "finanzen", "borsa":
            return category == "business"
        case "magazin", "panorama", "kultur", "seyahat", "reise", "astroloji", "saglik":
            return false
        default:
            return true
        }
    }

    private func keywords(for category: String) -> String? {
        switch (self, category) {
        case (.turkey, "sports"): return "futbol OR basketbol OR voleybol OR tenis OR \"Şampiyonlar Ligi\" OR \"Süper Lig\" OR Galatasaray OR Fenerbahçe OR Trabzonspor OR \"Beşiktaş JK\" OR \"Milli Takım\""
        case (.turkey, "technology"): return "teknoloji OR \"yapay zeka\" OR yazılım OR \"akıllı telefon\" OR \"siber güvenlik\" OR robotik OR iPhone OR Android OR işlemci OR OpenAI OR uydu"
        case (.turkey, "business"): return "ekonomi OR finans OR borsa OR faiz OR enflasyon OR döviz OR BIST OR \"gram altın\" OR \"altın fiyatları\" OR \"dolar kuru\""
        case (.germany, "sports"): return "Fußball OR Bundesliga OR Basketball OR Tennis OR Handball OR Formel-1 OR \"Champions League\""
        case (.germany, "technology"): return "Technologie OR \"Künstliche Intelligenz\" OR Software OR Smartphone OR Digitalisierung OR Cybersicherheit OR Robotik OR iPhone OR Android OR OpenAI"
        case (.germany, "business"): return "Wirtschaft OR Börse OR Finanzen OR Aktien OR Zinsen OR Inflation"
        default: return nil
        }
    }
}
