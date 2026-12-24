import SwiftUI

enum NewsCategory: String, CaseIterable {
    case general, technology, sports, business

    var title: LocalizedStringKey {
        switch self {
        case .general: "Gündem"
        case .technology: "Teknoloji"
        case .sports: "Spor"
        case .business: "Finans"
        }
    }
}

struct CategoryView: View {
    let category: NewsCategory
    @StateObject private var model: NewsViewModel

    init(category: NewsCategory, general: NewsViewModel) {
        self.category = category
        _model = StateObject(wrappedValue: category == .general
                             ? general : NewsViewModel(category: category.rawValue))
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if let error = model.errorMessage {
                    Text(error).font(.footnote).foregroundColor(.red)
                        .padding(.horizontal).accessibilityIdentifier("newsErrorMessage")
                } else if let notice = model.noticeMessage {
                    Text(notice).font(.footnote).foregroundStyle(.secondary).padding(.horizontal)
                }
                if model.showsSkeleton { NewsSkeleton() }
                NewsList(articles: model.articles, pager: model.pager, loadMore: model.loadMore)
            }
            .padding(.top)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(category.title)
        .modifier(NewsRefresh(model: model))
    }
}
