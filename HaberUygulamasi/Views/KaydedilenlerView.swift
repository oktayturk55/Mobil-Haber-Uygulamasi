import SwiftUI

struct KaydedilenlerView: View {
    @EnvironmentObject private var bookmarks: BookmarkStore

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                if bookmarks.bookmarkedArticles.isEmpty {
                    Text("Henüz favori haber eklenmemiş.")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding()
                } else {
                    ScrollView {
                        VStack(spacing: 12) {
                            ForEach(bookmarks.bookmarkedArticles) { article in
                                NavigationLink(destination: HaberDetayView(article: article)) {
                                    CardView(article: article)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.top)
                    }
                    .background(Color(.systemGroupedBackground))
                }
            }
            .navigationTitle("Kaydedilenler")
        }
    }
}
