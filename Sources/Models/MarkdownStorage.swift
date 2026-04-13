import Foundation

/// Manages reading/writing daily task data as Markdown files.
/// Structure: ~/DailyTracker/{year}/{month}/{month_day}.md
/// Example:   ~/DailyTracker/2026/apr/apr_13.md
class MarkdownStorage {
    
    static let shared = MarkdownStorage()
    
    /// Root directory: ~/DailyTracker
    private let baseDirectory: URL = {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return home.appendingPathComponent("DailyTracker", isDirectory: true)
    }()
    
    private let fileManager = FileManager.default
    
    private init() {
        // Ensure base directory exists
        ensureDirectoryExists(baseDirectory)
    }
    
    // MARK: - Path Helpers
    
    /// Returns lowercase 3-letter month abbreviation, e.g. "apr"
    private func monthFolder(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"
        return formatter.string(from: date).lowercased()
    }
    
    /// Returns filename like "apr_13.md"
    private func fileName(for date: Date) -> String {
        let month = monthFolder(for: date)
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        let day = formatter.string(from: date)
        return "\(month)_\(day).md"
    }
    
    /// Returns 4-digit year string, e.g. "2026"
    private func yearFolder(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy"
        return formatter.string(from: date)
    }
    
    /// Full file path: ~/DailyTracker/{year}/{month}/{month_day}.md
    func filePath(for date: Date) -> URL {
        let year = yearFolder(for: date)
        let month = monthFolder(for: date)
        let monthDir = baseDirectory
            .appendingPathComponent(year, isDirectory: true)
            .appendingPathComponent(month, isDirectory: true)
        return monthDir.appendingPathComponent(fileName(for: date))
    }
    
    // MARK: - Read / Write
    
    /// Load tasks for a specific date from its markdown file.
    /// Returns an empty array if the file doesn't exist.
    func loadTasks(for date: Date) -> [TaskItem] {
        let path = filePath(for: date)
        guard fileManager.fileExists(atPath: path.path) else { return [] }
        
        do {
            let content = try String(contentsOf: path, encoding: .utf8)
            return parseTasks(from: content, dateString: date.simpleDateString)
        } catch {
            print("[MarkdownStorage] Failed to read \(path.path): \(error)")
            return []
        }
    }
    
    /// Save tasks for a specific date as a markdown checklist file.
    /// Creates the month directory if it doesn't exist.
    /// If tasks array is empty, removes the file (but never the folder).
    func saveTasks(_ tasks: [TaskItem], for date: Date) {
        let path = filePath(for: date)
        
        if tasks.isEmpty {
            // Remove file if no tasks, but never remove the folder
            deleteDay(for: date)
            return
        }
        
        // Ensure month directory exists
        let monthDir = path.deletingLastPathComponent()
        ensureDirectoryExists(monthDir)
        
        let content = renderMarkdown(tasks: tasks, for: date)
        do {
            try content.write(to: path, atomically: true, encoding: .utf8)
        } catch {
            print("[MarkdownStorage] Failed to write \(path.path): \(error)")
        }
    }
    
    /// Delete only the specific day's .md file. Never deletes folders.
    func deleteDay(for date: Date) {
        let path = filePath(for: date)
        guard fileManager.fileExists(atPath: path.path) else { return }
        do {
            try fileManager.removeItem(at: path)
        } catch {
            print("[MarkdownStorage] Failed to delete \(path.path): \(error)")
        }
    }
    
    // MARK: - Migration from UserDefaults
    
    /// One-time migration: reads all tasks from UserDefaults,
    /// groups them by date, writes each group to a markdown file,
    /// then clears the UserDefaults key.
    func migrateFromUserDefaults() {
        let key = "daily_tracker_tasks"
        guard let savedData = UserDefaults.standard.data(forKey: key),
              let allTasks = try? JSONDecoder().decode([TaskItem].self, from: savedData),
              !allTasks.isEmpty else { return }
        
        print("[MarkdownStorage] Migrating \(allTasks.count) tasks from UserDefaults...")
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        
        // Group tasks by their dateString
        let grouped = Dictionary(grouping: allTasks) { $0.dateString }
        
        for (dateStr, tasks) in grouped {
            guard let date = formatter.date(from: dateStr) else { continue }
            
            // Only write if no file exists yet (don't overwrite existing markdown)
            let path = filePath(for: date)
            if !fileManager.fileExists(atPath: path.path) {
                saveTasks(tasks, for: date)
            }
        }
        
        // Clear UserDefaults after successful migration
        UserDefaults.standard.removeObject(forKey: key)
        print("[MarkdownStorage] Migration complete. UserDefaults key cleared.")
    }
    
    // MARK: - Markdown Rendering
    
    private func renderMarkdown(tasks: [TaskItem], for date: Date) -> String {
        let headerFormatter = DateFormatter()
        headerFormatter.dateFormat = "MMMM d, yyyy"
        let header = "# Tasks for \(headerFormatter.string(from: date))\n\n"
        
        let lines = tasks.map { task -> String in
            let checkbox = task.isCompleted ? "[x]" : "[ ]"
            return "- \(checkbox) \(task.title)"
        }
        
        return header + lines.joined(separator: "\n") + "\n"
    }
    
    // MARK: - Markdown Parsing
    
    private func parseTasks(from content: String, dateString: String) -> [TaskItem] {
        var tasks: [TaskItem] = []
        let lines = content.components(separatedBy: .newlines)
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            
            if trimmed.hasPrefix("- [x] ") {
                let title = String(trimmed.dropFirst(6))
                tasks.append(TaskItem(title: title, isCompleted: true, dateString: dateString))
            } else if trimmed.hasPrefix("- [ ] ") {
                let title = String(trimmed.dropFirst(6))
                tasks.append(TaskItem(title: title, isCompleted: false, dateString: dateString))
            }
        }
        
        return tasks
    }
    
    // MARK: - Utils
    
    private func ensureDirectoryExists(_ url: URL) {
        if !fileManager.fileExists(atPath: url.path) {
            do {
                try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
            } catch {
                print("[MarkdownStorage] Failed to create directory \(url.path): \(error)")
            }
        }
    }
}
