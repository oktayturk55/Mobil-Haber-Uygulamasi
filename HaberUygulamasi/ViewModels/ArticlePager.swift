import SwiftUI
import Combine

@MainActor
final class ArticlePager: ObservableObject {
    @Published private(set) var next: Int?
    @Published private(set) var loading = false
    @Published private(set) var error: LocalizedStringKey?
    private var generation = 0
    private var base: URL?

    func reset(url: URL? = nil, next: Int? = nil) {
        generation += 1
        base = url
        self.next = next
        loading = false
        error = nil
    }

    func load(using fetch: @MainActor (URL) async throws -> NewsResponse,
              append: ([Article]) -> Void) async {
        guard !loading, let page = next, let base,
              var parts = URLComponents(url: base, resolvingAgainstBaseURL: false) else { return }
        // Preserve the original percent encoding, including literal plus signs in search terms.
        parts.percentEncodedQuery = (parts.percentEncodedQuery ?? "") + "&page=\(page)"
        guard let url = parts.url else { return }
        let current = generation
        loading = true
        error = nil
        defer { if generation == current { loading = false } }
        do {
            let response = try await fetch(url)
            guard generation == current, !Task.isCancelled else { return }
            next = response.nextPage(after: page)
            append(response.articles)
        } catch {
            guard generation == current, !Task.isCancelled else { return }
            if let failure = error as? NewsAPI.Failure {
                if failure.endOfResults { next = nil }
                else { self.error = failure.message }
            } else {
                self.error = "Haberler yüklenemedi. Lütfen tekrar deneyin."
            }
        }
    }
}
