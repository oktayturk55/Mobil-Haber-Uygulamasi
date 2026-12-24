import SwiftUI

struct NewsImage: View {
    let address: String?
    var fit = false
    var body: some View {
        NewsImageContent(address: address, fit: fit).id(address)
    }
}

private struct NewsImageContent: View {
    let address: String?
    let fit: Bool
    @ObservedObject private var network = NetworkMonitor.shared
    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: fit ? .fit : .fill)
            } else {
                ZStack {
                    if failed {
                        LinearGradient(colors: [.indigo.opacity(0.85), .blue],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                        Image(systemName: "newspaper.fill")
                            .font(.largeTitle)
                            .foregroundStyle(.white.opacity(0.9))
                    } else {
                        SkeletonBlock()
                    }
                }
                .aspectRatio(fit ? 16.0 / 9 : nil, contentMode: fit ? .fit : .fill)
            }
        }
        .accessibilityHidden(true)
        .task(id: network.isConnected) {
            guard let address, let url = URL(string: address),
                  ["https", "http"].contains(url.scheme?.lowercased() ?? ""),
                  url.host?.isEmpty == false else {
                failed = true
                return
            }
            if image != nil { return }
            failed = false
            let result = await NewsImageCache.shared.image(for: url, online: network.isConnected)
            guard !Task.isCancelled else { return }
            image = result
            failed = result == nil
        }
    }
}
