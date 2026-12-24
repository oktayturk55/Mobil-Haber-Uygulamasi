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

    func newsURL(category: String) -> URL? {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "newsapi.org"
        switch self {
        case .usa:
            components.path = "/v2/top-headlines"
            components.queryItems = [
                URLQueryItem(name: "country", value: rawValue),
                URLQueryItem(name: "category", value: category)
            ]
        case .turkey, .germany:
            // Everything supports publisher and language filters, but no category parameter.
            let domains = self == .turkey
                ? "aa.com.tr,ntv.com.tr,hurriyet.com.tr,haberturk.com,sozcu.com.tr,trthaber.com,milliyet.com.tr"
                : "tagesschau.de,spiegel.de,zeit.de,welt.de"
            components.path = "/v2/everything"
            var items = [
                URLQueryItem(name: "domains", value: domains),
                URLQueryItem(name: "language", value: rawValue),
                URLQueryItem(name: "sortBy", value: "publishedAt"),
                URLQueryItem(name: "pageSize", value: "20")
            ]
            if let keywords = keywords(for: category) {
                items.append(URLQueryItem(name: "q", value: keywords))
                items.append(URLQueryItem(name: "searchIn", value: "title"))
            }
            components.queryItems = items
        }
        return components.url
    }

    private func keywords(for category: String) -> String? {
        switch (self, category) {
        case (.turkey, "sports"): return "futbol OR basketbol OR voleybol OR spor OR \"Süper Lig\" OR Galatasaray OR Fenerbahçe OR Beşiktaş"
        case (.turkey, "technology"): return "teknoloji OR \"yapay zeka\" OR yazılım OR \"akıllı telefon\" OR siber OR robot OR Apple OR Google"
        case (.turkey, "business"): return "ekonomi OR finans OR borsa OR faiz OR enflasyon OR döviz OR BIST OR \"gram altın\" OR \"altın fiyatları\" OR \"dolar kuru\""
        case (.germany, "sports"): return "Fußball OR Sport OR Bundesliga OR Basketball OR Tennis"
        case (.germany, "technology"): return "Technologie OR KI OR Software OR Smartphone OR Digitalisierung OR Apple OR Google"
        case (.germany, "business"): return "Wirtschaft OR Börse OR Finanzen OR Aktien OR Zinsen OR Inflation"
        default: return nil
        }
    }
}
