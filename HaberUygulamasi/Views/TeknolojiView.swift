import SwiftUI

struct TeknolojiView: View {
    @StateObject private var viewModel = NewsViewModel(category: "technology")

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage).font(.footnote).foregroundColor(.red).padding(.horizontal).accessibilityIdentifier("newsErrorMessage")
                } else if let noticeMessage = viewModel.noticeMessage {
                    Text(noticeMessage).font(.footnote).foregroundColor(.secondary).padding(.horizontal)
                }
                if viewModel.showsSkeleton { NewsSkeleton() }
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
        .modifier(NewsRefresh(model: viewModel))
    }
}
