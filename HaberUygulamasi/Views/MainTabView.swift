import SwiftUI

struct MainTabView: View {
    @AppStorage("isDarkMode") private var isDarkMode = true
    @AppStorage(NewsCountry.preferenceKey) private var country: NewsCountry = .turkey
    @StateObject private var bookmarks = BookmarkStore()

    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            AnaSayfaView().tabItem { Label("Ana Sayfa", systemImage: "house") }.tag(0)
            AramaView().tabItem { Label("Arama", systemImage: "magnifyingglass") }.tag(1)
            KaydedilenlerView().tabItem { Label("Kaydedilenler", systemImage: "bookmark") }.tag(2)
            AyarlarView().tabItem { Label("Ayarlar", systemImage: "gear") }.tag(3)
        }
        .id(country)
        .environment(\.locale, country.locale)
        .environmentObject(bookmarks)
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }
}
