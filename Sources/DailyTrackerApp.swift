import SwiftUI
import ServiceManagement
import UserNotifications

/// AppDelegate handles notification center delegation so notifications
/// can be displayed even when the app is in the foreground.
class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().delegate = self
    }
    
    // Show notifications even when the app is in the foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}

@main
struct DailyTrackerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    init() {
        // Automatically try to register for Login Startup
        do {
            if SMAppService.mainApp.status == .notRegistered {
                try SMAppService.mainApp.register()
                print("Successfully registered for login startup.")
            }
        } catch {
            print("Failed to register for login startup: \(error.localizedDescription)")
        }
    }

    var body: some Scene {
        WindowGroup("Daily Tracker") {
            TrackerView()
                .frame(minWidth: 400, minHeight: 500)
        }
        
        MenuBarExtra("Tasks", systemImage: "checklist") {
            TrackerView()
                .frame(width: 400, height: 450)
        }
        .menuBarExtraStyle(.window)
    }
}
