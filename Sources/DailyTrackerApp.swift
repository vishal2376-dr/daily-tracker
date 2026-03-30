import SwiftUI
import ServiceManagement

@main
struct DailyTrackerApp: App {
    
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
