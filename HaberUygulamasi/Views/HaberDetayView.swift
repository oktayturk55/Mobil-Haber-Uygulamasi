import SwiftUI
import UIKit

struct HaberDetayView: View {
    let article: Article
    @EnvironmentObject private var bookmarks: BookmarkStore

    private var isBookmarked: Bool { bookmarks.isBookmarked(article) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let imageUrl = article.urlToImage, let url = URL(string: imageUrl) {
                    AsyncImage(url: url) { image in
                        image.resizable().aspectRatio(contentMode: .fit)
                    } placeholder: { ProgressView() }
                    .frame(maxWidth: .infinity)
                }

                Text(article.title).font(.title2).foregroundColor(.primary)
                Group {
                    if let description = article.description, !description.isEmpty {
                        Text(description)
                    } else {
                        Text("Detay bulunamadı")
                    }
                }
                .foregroundStyle(.secondary)

                HStack {
                    Button(action: {
                        bookmarks.toggleBookmark(for: article)
                    }) {
                        HStack {
                            Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                            isBookmarked ? Text("Kaydedildi") : Text("Kaydet")
                        }
                        .padding().foregroundColor(.white)
                        .background(Color.blue).cornerRadius(8)
                    }

                    Spacer()

                    Button(action: {
                        shareArticle(url: article.url)
                    }) {
                        HStack {
                            Image(systemName: "square.and.arrow.up")
                            Text("Paylaş")
                        }
                        .padding().foregroundColor(.white)
                        .background(Color.green).cornerRadius(8)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Detay")
    }

    private func shareArticle(url: String) {
        guard let shareURL = URL(string: url) else { return }
        let av = UIActivityViewController(activityItems: [shareURL], applicationActivities: nil)
        UIApplication.shared.windows.first?.rootViewController?.present(av, animated: true, completion: nil)
    }
}
