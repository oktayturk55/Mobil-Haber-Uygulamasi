import SwiftUI

struct AramaView: View {
    @StateObject private var model = NewsSearch()
    @State private var text = ""
    @State private var sort = SearchSort.newest
    @State private var submitted: NewsSearch.Request?
    @State private var task: Task<Void, Never>?
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Haber ara...", text: $text)
                        .focused($focused)
                        .submitLabel(.search)
                        .onSubmit { submit(text) }
                        .onChange(of: text) { _, value in
                            if value != submitted?.term {
                                task?.cancel()
                                submitted = nil
                            }
                        }
                    if !text.isEmpty {
                        Button { text = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                        }.accessibilityLabel("Temizle")
                    }
                }
                .padding(12)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)

                Picker("Sıralama", selection: $sort) {
                    Text("En yeni").tag(SearchSort.newest)
                    Text("En alakalı").tag(SearchSort.relevant)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .onChange(of: sort) { _, _ in
                    if submitted != nil { submit(text) }
                }

                if submitted == nil {
                    history
                } else {
                    switch model.state {
                    case .idle, .loading:
                        ProgressView("Aranıyor…").frame(maxHeight: .infinity)
                    case .failed(let message):
                        ContentUnavailableView {
                            Label(message, systemImage: "exclamationmark.circle")
                        } actions: {
                            Button("Tekrar dene") { submit(text) }
                        }
                    case .results(let articles, let offline):
                        if offline {
                            Label("Çevrimdışı arama", systemImage: "wifi.slash")
                                .font(.footnote).foregroundStyle(.secondary)
                        }
                        if articles.isEmpty {
                            ContentUnavailableView("Sonuç bulunamadı", systemImage: "magnifyingglass",
                                                   description: Text("Farklı bir kelime deneyin."))
                        } else {
                            ScrollView {
                                LazyVStack(spacing: 12) {
                                    ForEach(articles) { article in
                                        NavigationLink { HaberDetayView(article: article) } label: {
                                            CardView(article: article)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }.padding(.vertical)
                            }
                            .background(Color(.systemGroupedBackground))
                        }
                    }
                }
            }
            .navigationTitle("Arama")
        }
    }

    private var history: some View {
        List {
            Text("En az 3 karakter girip klavyeden Ara’ya basın.")
                .font(.footnote).foregroundStyle(.secondary)
            if !model.history.isEmpty {
                Section {
                    ForEach(model.history, id: \.self) { term in
                        Button { submit(term) } label: {
                            Label(term, systemImage: "clock.arrow.circlepath")
                        }
                        .swipeActions {
                            Button("Sil", role: .destructive) { model.remove(term) }
                        }
                    }
                } header: {
                    HStack {
                        Text("Son aramalar")
                        Spacer()
                        Button("Temizle") { model.clear() }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollDismissesKeyboard(.interactively)
    }

    private func submit(_ value: String) {
        focused = false
        text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        task?.cancel()
        let request = NewsSearch.Request(term: text, sort: sort)
        submitted = request
        task = Task { await model.search(request) }
    }
}
