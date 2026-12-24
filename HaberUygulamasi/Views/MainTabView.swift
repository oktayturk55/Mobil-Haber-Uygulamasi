import SwiftUI

struct MainTabView: View {
    @AppStorage("isDarkMode") private var isDarkMode = true
    @AppStorage(NewsCountry.preferenceKey) private var country: NewsCountry = .turkey
    @StateObject private var bookmarks = BookmarkStore()

    var body: some View {
        TabView {
            AnaSayfaView().id(country).tabItem { Label("Ana Sayfa", systemImage: "house") }
            AramaView().id(country).tabItem { Label("Arama", systemImage: "magnifyingglass") }
            KaydedilenlerView().tabItem { Label("Kaydedilenler", systemImage: "bookmark") }
            AyarlarView().tabItem { Label("Ayarlar", systemImage: "gear") }
        }
        .environmentObject(bookmarks)
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }
}
