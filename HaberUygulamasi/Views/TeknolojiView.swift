import SwiftUI

struct TeknolojiView: View {
    @StateObject var viewModel = NewsViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage).font(.footnote).foregroundColor(.red).padding(.horizontal).accessibilityIdentifier("newsErrorMessage")
                } else if let noticeMessage = viewModel.noticeMessage {
                    Text(noticeMessage).font(.footnote).foregroundColor(.secondary).padding(.horizontal)
                }
                ForEach(viewModel.articles) { article in
                    NavigationLink(destination: HaberDetayView(article: article)) {
                        CardView(article: article)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.top)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Teknoloji")
        .onAppear {
            viewModel.fetchNews(category: "technology")
        }
    }
}
