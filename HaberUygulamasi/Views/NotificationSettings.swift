import SwiftUI
import UserNotifications

struct NotificationSettings: View {
    @AppStorage(BookmarkNotifications.preferenceKey) private var enabled = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.openURL) private var openURL
    @State private var requesting = false
    @State private var denied = false
    @State private var failed = false

    var body: some View {
        Section("Bildirimler") {
            Toggle("Favoriye eklediğimde bildir", isOn: Binding(
                get: { enabled },
                set: { value in
                    if value {
                        requesting = true
                        Task { await enable() }
                    } else {
                        disable()
                    }
                }
            ))
            .disabled(requesting)
            .accessibilityIdentifier("bookmarkNotifications")

            if denied {
                Text("Bildirim izni kapalı.").font(.footnote).foregroundStyle(.secondary)
                Button("iOS Ayarlarını Aç") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                        openURL(url)
                    }
                }
            } else if failed {
                Text("Bildirim izni alınamadı.").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .task(id: phase) {
            guard phase == .active, !requesting else { return }
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            guard !Task.isCancelled, !requesting else { return }
            denied = settings.authorizationStatus == .denied
            if !BookmarkNotifications.allowed(settings.authorizationStatus), enabled { disable() }
        }
    }

    private func disable() {
        enabled = false
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [BookmarkNotifications.requestID])
    }

    private func enable() async {
        defer { requesting = false }
        failed = false
        let center = UNUserNotificationCenter.current()
        do {
            let status = await center.notificationSettings().authorizationStatus
            if status == .notDetermined {
                enabled = try await center.requestAuthorization(options: [.alert, .sound])
            } else {
                enabled = BookmarkNotifications.allowed(status)
            }
            denied = !enabled
        } catch {
            failed = true
        }
    }
}
