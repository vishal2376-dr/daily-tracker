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
    @Published var tasks: [TaskItem] = [] {
        didSet {
            saveTasks()
        }
    }
    
    @Published var selectedDate: Date = Date()
    @Published var todayDate: Date = Date()
    
    @Published var reminderTime: Date = Calendar.current.date(bySettingHour: 11, minute: 0, second: 0, of: Date()) ?? Date() {
        didSet {
            saveSettings()
            scheduleDailyReminder()
        }
    }
    
    var filteredTasks: [TaskItem] {
        let currentStr = selectedDate.simpleDateString
        return tasks.filter { $0.dateString == currentStr }
    }
    
    var currentStreak: Int {
        let calendar = Calendar.current
        var streak = 0
        var checkDate = todayDate
        
        let todayStr = checkDate.simpleDateString
        let todaysTasks = tasks.filter { $0.dateString == todayStr }
        
        if todaysTasks.isEmpty {
            checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
        } else if todaysTasks.allSatisfy({ $0.isCompleted }) {
            streak += 1
            checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
        } else {
            checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
        }
        
        while true {
            let dateStr = checkDate.simpleDateString
            let dayTasks = tasks.filter { $0.dateString == dateStr }
            if !dayTasks.isEmpty && dayTasks.allSatisfy({ $0.isCompleted }) {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
            } else {
                break
            }
        }
        
        return streak
    }
    
    private let tasksKey = "daily_tracker_tasks"
    private let settingsKey = "daily_tracker_reminder_time"
    
    init() {
        loadTasks()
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
        }
    }
    
    func addTask(title: String) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else { return }
        
        let newTask = TaskItem(title: trimmedTitle, dateString: selectedDate.simpleDateString)
        tasks.insert(newTask, at: 0)
    }
    
    func toggleTask(_ task: TaskItem) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].isCompleted.toggle()
        }
    }
    
    func updateTaskTitle(_ task: TaskItem, newTitle: String) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index].title = newTitle
        }
    }
    
    func deleteTask(_ task: TaskItem) {
        tasks.removeAll(where: { $0.id == task.id })
    }
    
    func copyTaskToNextDay(_ task: TaskItem) {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        guard let currentDate = formatter.date(from: task.dateString),
              let nextDate = Calendar.current.date(byAdding: .day, value: 1, to: currentDate) else { return }
        
        let newTask = TaskItem(title: task.title, dateString: formatter.string(from: nextDate))
        tasks.insert(newTask, at: 0)
    }
    
    func clearAllTasks() {
        let currentStr = selectedDate.simpleDateString
        tasks.removeAll(where: { $0.dateString == currentStr })
    }
    
    private func saveTasks() {
        if let encodedData = try? JSONEncoder().encode(tasks) {
            UserDefaults.standard.set(encodedData, forKey: tasksKey)
        }
    }
    
    private func saveSettings() {
        UserDefaults.standard.set(reminderTime, forKey: settingsKey)
    }
    
    private func loadTasks() {
        if let savedData = UserDefaults.standard.data(forKey: tasksKey),
           let decodedTasks = try? JSONDecoder().decode([TaskItem].self, from: savedData) {
            self.tasks = decodedTasks
        }
    }
    
    // Notification Logic
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            if granted {
                self.scheduleDailyReminder()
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
                print("Failed to schedule notification: \(error)")
            }
        }
    }
}
