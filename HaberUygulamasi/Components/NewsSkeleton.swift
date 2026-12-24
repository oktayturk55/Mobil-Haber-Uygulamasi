import SwiftUI

struct SkeletonBlock: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulsing = false

    var body: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(Color.primary.opacity(pulsing ? 0.16 : 0.07))
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.85).repeatForever(), value: pulsing)
            .onAppear { pulsing = true }
    }
}

struct NewsSkeleton: View {
    var body: some View {
        VStack(spacing: 12) {
            ForEach(0..<5, id: \.self) { _ in
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 9) {
                        SkeletonBlock().frame(height: 16)
                        SkeletonBlock().frame(height: 16).padding(.trailing, 36)
                        SkeletonBlock().frame(height: 11)
                        SkeletonBlock().frame(height: 11).padding(.trailing, 60)
                    }
                    SkeletonBlock().frame(width: 100, height: 80)
                }
                .padding()
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.horizontal)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Haberler yükleniyor")
        .accessibilityIdentifier("newsSkeleton")
    }
}
