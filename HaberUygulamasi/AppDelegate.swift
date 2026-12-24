import UIKit
import UserNotifications

enum BookmarkNotifications {
    static let preferenceKey = "bookmarkNotificationsEnabled"
    static let requestID = "bookmark.saved"

    static func allowed(_ status: UNAuthorizationStatus) -> Bool {
        switch status {
        case .authorized, .provisional, .ephemeral: true
        default: false
        }
    }
}

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let enabled = UserDefaults.standard.bool(forKey: BookmarkNotifications.preferenceKey)
        completionHandler(enabled ? [.banner, .sound] : [])
    }
}
