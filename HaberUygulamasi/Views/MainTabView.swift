import SwiftUI

struct MainTabView: View {
    @AppStorage("isDarkMode") private var isDarkMode = true
    @AppStorage(NewsCountry.preferenceKey) private var country: NewsCountry = .turkey

    @State private var selectedTab = 0

    var body: some View {
        CountryTabs(country: country, selectedTab: $selectedTab)
            .id(country)
            .environment(\.locale, country.locale)
            .preferredColorScheme(isDarkMode ? .dark : .light)
    }
}

private struct CountryTabs: View {
    @Binding var selectedTab: Int
    @StateObject private var bookmarks: BookmarkStore

    init(country: NewsCountry, selectedTab: Binding<Int>) {
        _selectedTab = selectedTab
        _bookmarks = StateObject(wrappedValue: BookmarkStore(country: country))
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            AnaSayfaView().tabItem { Label("Ana Sayfa", systemImage: "house") }.tag(0)
            AramaView().tabItem { Label("Arama", systemImage: "magnifyingglass") }.tag(1)
            KaydedilenlerView().tabItem { Label("Kaydedilenler", systemImage: "bookmark") }.tag(2)
            AyarlarView().tabItem { Label("Ayarlar", systemImage: "gear") }.tag(3)
        }
        .environmentObject(bookmarks)
    }
}
