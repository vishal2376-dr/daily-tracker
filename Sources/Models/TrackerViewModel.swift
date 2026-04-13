import Foundation
import SwiftUI
import UserNotifications
#if canImport(AppKit)
import AppKit
#endif

// Helper for date formatting
extension Date {
    var simpleDateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: self)
    }
}

struct TaskItem: Identifiable, Codable {
    var id: UUID = UUID()
    var title: String
    var isCompleted: Bool = false
    var dateString: String
    
    enum CodingKeys: String, CodingKey {
        case id, title, isCompleted, dateString
    }
    
    init(id: UUID = UUID(), title: String, isCompleted: Bool = false, dateString: String) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.dateString = dateString
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        isCompleted = try container.decode(Bool.self, forKey: .isCompleted)
        dateString = try container.decodeIfPresent(String.self, forKey: .dateString) ?? Date().simpleDateString
    }
}

class TrackerViewModel: ObservableObject {
    /// Tasks for the currently selected date only (loaded from markdown file)
    @Published var tasks: [TaskItem] = []
    
    @Published var selectedDate: Date = Date() {
        didSet {
            reloadTasksForSelectedDate()
        }
    }
    @Published var todayDate: Date = Date()
    
    /// Week offset from the current week. 0 = this week, -1 = last week, +1 = next week.
    @Published var weekOffset: Int = 0
    
    @Published var reminderTime: Date = Calendar.current.date(bySettingHour: 11, minute: 0, second: 0, of: Date()) ?? Date() {
        didSet {
            saveSettings()
            scheduleDailyReminder()
        }
    }
    
    var filteredTasks: [TaskItem] {
        return tasks
    }
    
    var currentStreak: Int {
        let calendar = Calendar.current
        var streak = 0
        var checkDate = todayDate
        
        let todaysTasks = MarkdownStorage.shared.loadTasks(for: checkDate)
        
        if todaysTasks.isEmpty {
            checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
        } else if todaysTasks.allSatisfy({ $0.isCompleted }) {
            streak += 1
            checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
        } else {
            checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
        }
        
        // Look back up to 365 days to avoid infinite loops
        for _ in 0..<365 {
            let dayTasks = MarkdownStorage.shared.loadTasks(for: checkDate)
            if !dayTasks.isEmpty && dayTasks.allSatisfy({ $0.isCompleted }) {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
            } else {
                break
            }
        }
        
        return streak
    }
    
    private let settingsKey = "daily_tracker_reminder_time"
    
    init() {
        // Migrate existing UserDefaults data to markdown files (one-time)
        MarkdownStorage.shared.migrateFromUserDefaults()
        
        // Load tasks for today
        reloadTasksForSelectedDate()
        
        if let savedTime = UserDefaults.standard.object(forKey: settingsKey) as? Date {
            self.reminderTime = savedTime
        }
        requestNotificationPermission()
        
        // Setup Date Refresh Listeners
        NotificationCenter.default.addObserver(forName: .NSCalendarDayChanged, object: nil, queue: .main) { [weak self] _ in
            self?.refreshToTodayIfNeeded()
        }
        
        #if canImport(AppKit)
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refreshToTodayIfNeeded()
        }
        #endif
        
        NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            self?.refreshToTodayIfNeeded()
        }
        
        refreshToTodayIfNeeded()
    }
    
    private func refreshToTodayIfNeeded() {
        let calendar = Calendar.current
        let unreactiveToday = Date()
        if !calendar.isDate(todayDate, inSameDayAs: unreactiveToday) {
            todayDate = unreactiveToday
            selectedDate = unreactiveToday
            weekOffset = 0
        }
    }
    
    /// Reload tasks from the markdown file for the currently selected date
    private func reloadTasksForSelectedDate() {
        tasks = MarkdownStorage.shared.loadTasks(for: selectedDate)
    }
    
    /// Save current tasks to the markdown file for the selected date
    private func saveCurrentTasks() {
        MarkdownStorage.shared.saveTasks(tasks, for: selectedDate)
    }
    
    func addTask(title: String) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }
        
        let newTask = TaskItem(title: trimmedTitle, dateString: selectedDate.simpleDateString)
        tasks.insert(newTask, at: 0)
        saveCurrentTasks()
    }
    
    func toggleTask(_ task: TaskItem) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].isCompleted.toggle()
            saveCurrentTasks()
        }
    }
    
    func updateTaskTitle(_ task: TaskItem, newTitle: String) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].title = newTitle
            saveCurrentTasks()
        }
    }
    
    func deleteTask(_ task: TaskItem) {
        tasks.removeAll(where: { $0.id == task.id })
        saveCurrentTasks()
    }
    
    func copyTaskToNextDay(_ task: TaskItem) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let currentDate = formatter.date(from: task.dateString),
              let nextDate = Calendar.current.date(byAdding: .day, value: 1, to: currentDate) else { return }
        
        // Load existing tasks for the next day, add the new one, and save
        var nextDayTasks = MarkdownStorage.shared.loadTasks(for: nextDate)
        let newTask = TaskItem(title: task.title, dateString: formatter.string(from: nextDate))
        nextDayTasks.insert(newTask, at: 0)
        MarkdownStorage.shared.saveTasks(nextDayTasks, for: nextDate)
    }
    
    /// Clears all tasks for the selected day (deletes the .md file, never the folder)
    func clearAllTasks() {
        tasks.removeAll()
        MarkdownStorage.shared.deleteDay(for: selectedDate)
    }
    
    // MARK: - Week Navigation
    
    func goToPreviousWeek() {
        weekOffset -= 1
    }
    
    func goToNextWeek() {
        weekOffset += 1
    }
    
    func resetToCurrentWeek() {
        weekOffset = 0
        selectedDate = todayDate
    }
    
    private func saveSettings() {
        UserDefaults.standard.set(reminderTime, forKey: settingsKey)
    }
    
    // Notification Logic
    private func requestNotificationPermission() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("[Notifications] Authorization error: \(error)")
            }
            print("[Notifications] Permission granted: \(granted)")
            if granted {
                DispatchQueue.main.async {
                    self.scheduleDailyReminder()
                }
            }
        }
        
        // Also check existing permission status and schedule if already granted
        center.getNotificationSettings { settings in
            if settings.authorizationStatus == .authorized {
                DispatchQueue.main.async {
                    self.scheduleDailyReminder()
                }
            }
        }
    }
    
    private func scheduleDailyReminder() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        
        let content = UNMutableNotificationContent()
        content.title = "Daily Tracker"
        content.body = "Keep your streak alive! Don't forget to track your tasks today 🔥"
        content.sound = .default
        
        let components = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        
        let request = UNNotificationRequest(identifier: "dailyReminder", content: content, trigger: trigger)
        center.add(request) { error in
            if let error = error {
                print("[Notifications] Failed to schedule: \(error)")
            } else {
                print("[Notifications] Reminder scheduled for \(components.hour ?? 0):\(String(format: "%02d", components.minute ?? 0))")
            }
        }
    }
}

