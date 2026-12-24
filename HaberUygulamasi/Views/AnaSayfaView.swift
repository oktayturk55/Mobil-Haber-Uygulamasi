import SwiftUI
import Combine

struct AnaSayfaView: View {
    @StateObject var viewModel = NewsViewModel()
    @State private var currentIndex = 0
    let timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    var gorselliHaberler: [Article] {
        viewModel.articles.filter { $0.urlToImage != nil }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundColor(.red)
                        .padding(.horizontal)
                        .accessibilityIdentifier("newsErrorMessage")
                } else if let noticeMessage = viewModel.noticeMessage {
                    Text(noticeMessage)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 20) {
                        ForEach(NewsCategory.allCases, id: \.self) { category in
                            NavigationLink {
                                CategoryView(category: category, general: viewModel)
                            } label: {
                                kategoriButonu(category.title)
                            }
                            .accessibilityIdentifier("category." + category.rawValue)
                        }
                    }.padding(.horizontal)
                }

                ScrollView {
                    LazyVStack(spacing: 12) {
                        slider
                        if viewModel.showsSkeleton { NewsSkeleton() }
                        NewsList(articles: viewModel.articles, pager: viewModel.pager, loadMore: viewModel.loadMore)
                    }
                }
                .background(Color(.systemGroupedBackground))
                .modifier(NewsRefresh(model: viewModel))
                .onChange(of: gorselliHaberler.count) { _, count in
                    if currentIndex >= count { currentIndex = 0 }
                }
            }
            .navigationTitle("Haberler")
        }
    }

    @ViewBuilder
    private var slider: some View {
        if viewModel.showsSkeleton {
            SkeletonBlock()
                .frame(height: 220)
                .padding(.horizontal)
                .padding(.vertical, 10)
                .accessibilityHidden(true)
        } else if !gorselliHaberler.isEmpty {
            TabView(selection: $currentIndex) {
                ForEach(Array(gorselliHaberler.prefix(5).enumerated()), id: \.offset) { index, article in
                    NavigationLink(destination: HaberDetayView(article: article)) {
                        GeometryReader { geometry in
                            NewsImage(address: article.urlToImage)
                                .frame(width: geometry.size.width, height: geometry.size.height)
                                .background(Color.secondary.opacity(0.3))
                                .overlay(LinearGradient(colors: [.black.opacity(0.75), .clear],
                                                        startPoint: .bottom, endPoint: .top))
                                .overlay(alignment: .bottomLeading) {
                                    Text(article.title)
                                        .font(.headline)
                                        .foregroundColor(.white)
                                        .multilineTextAlignment(.leading)
                                        .padding(12)
                                        .padding(.bottom, 16)
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .contentShape(Rectangle())
                        }
                        .frame(height: 220)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal)
                    .accessibilityIdentifier("headline.\(index)")
                    .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle())
            .frame(height: 240)
            .onReceive(timer) { _ in
                withAnimation {
                    currentIndex = (currentIndex + 1) % max(gorselliHaberler.prefix(5).count, 1)
                }
            }
        }
    }

    private func kategoriButonu(_ ad: LocalizedStringKey) -> some View {
        Text(ad).font(.subheadline)
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(Color.blue.opacity(0.2)).cornerRadius(10)
    }
}
