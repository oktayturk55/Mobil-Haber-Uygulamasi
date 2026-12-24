import SwiftUI

struct NewsRefresh: ViewModifier {
    let model: NewsViewModel
    @ObservedObject var network: NetworkMonitor = .shared

    func body(content: Content) -> some View {
        content
            .scrollBounceBehavior(.always, axes: .vertical)
            .refreshable {
                await model.load(online: network.isConnected, force: true)
            }
            .task(id: network.isConnected) {
                await model.load(online: network.isConnected)
            }
    }
}
