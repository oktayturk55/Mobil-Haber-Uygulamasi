import SwiftUI
import SafariServices

struct HaberDetayView: View {
    let article: Article
    @EnvironmentObject private var bookmarks: BookmarkStore
    @State private var showingReader = false

    private var isBookmarked: Bool { bookmarks.isBookmarked(article) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let imageURL = article.urlToImage.flatMap(URL.init(string:)) {
                    AsyncImage(url: imageURL) { phase in
                        switch phase {
                        case .success(let image): image.resizable().scaledToFit()
                        case .empty: ProgressView().padding()
                        default: EmptyView()
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Text(article.title).font(.title2.bold())
                VStack(alignment: .leading, spacing: 4) {
                    if let publisher = article.source?.name ?? article.webURL?.host {
                        Label(publisher, systemImage: "newspaper")
                    }
                    if let date = article.publicationDate {
                        Label {
                            Text(date, format: .dateTime.day().month(.wide).year().hour().minute())
                        } icon: { Image(systemName: "clock") }
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                if let description = article.description, !description.isEmpty {
                    Text(description).lineSpacing(4)
                } else {
                    Text("Detay bulunamadı").foregroundStyle(.secondary)
                }

                if let url = article.webURL {
                    Button { showingReader = true } label: {
                        Label("Haberin Tamamını Oku", systemImage: "safari")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .sheet(isPresented: $showingReader) {
                        ArticleBrowser(url: url).ignoresSafeArea()
                    }
                } else {
                    Text("Haber bağlantısı geçersiz.").foregroundStyle(.secondary)
                }

                HStack {
                    Button { bookmarks.toggleBookmark(for: article) } label: {
                        if isBookmarked {
                            Label("Kaydedildi", systemImage: "bookmark.fill")
                        } else {
                            Label("Kaydet", systemImage: "bookmark")
                        }
                    }
                    Spacer()
                    if let url = article.webURL {
                        ShareLink(item: url) { Label("Paylaş", systemImage: "square.and.arrow.up") }
                    }
                }
                .buttonStyle(.bordered)
            }
            .padding()
        }
        .navigationTitle("Detay")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ArticleBrowser: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
