import SwiftUI

struct NewsList: View {
    let articles: [Article]
    @ObservedObject var pager: ArticlePager
    let loadMore: () async -> Void

    var body: some View {
        ForEach(articles) { article in
            NavigationLink { HaberDetayView(article: article) } label: {
                CardView(article: article)
            }
            .buttonStyle(.plain)
        }

        if let page = pager.next {
            if let error = pager.error {
                Text(error).font(.footnote).foregroundStyle(.secondary)
                Button("Tekrar dene") { Task { await loadMore() } }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .accessibilityIdentifier("nextPage")
                    .onScrollVisibilityChange(threshold: 0.1) { visible in
                        guard visible, pager.next == page else { return }
                        Task { await loadMore() }
                    }
                    .id(page)
            }
        }
    }
}
