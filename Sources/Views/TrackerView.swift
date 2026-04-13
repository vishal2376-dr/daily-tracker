import SwiftUI

struct TrackerView: View {
    @StateObject private var viewModel = TrackerViewModel()
    @State private var newTaskTitle: String = ""
    @State private var showingSettings = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                Text("Daily Tracker")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                
                if viewModel.currentStreak > 0 {
                    HStack(spacing: 4) {
                        Text("\(viewModel.currentStreak)")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                        Text("🔥")
                            .font(.system(size: 11))
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.15))
                    .foregroundColor(.orange)
                    .cornerRadius(6)
                    .animation(.spring(), value: viewModel.currentStreak)
                }
                
                Spacer()
                
                Button(action: {
                    showingSettings.toggle()
                }) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 15))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(PlainButtonStyle())
                .popover(isPresented: $showingSettings) {
                    SettingsView(viewModel: viewModel)
                }
                
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        viewModel.clearAllTasks()
                    }
                }) {
                    Text("Clear Day")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(.red)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.red.opacity(0.1))
                        .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)
            
            // Calendar Header with Navigation Arrows
            WeekCalendarView(
                selectedDate: $viewModel.selectedDate,
                todayDate: viewModel.todayDate,
                weekOffset: $viewModel.weekOffset,
                onPreviousWeek: { viewModel.goToPreviousWeek() },
                onNextWeek: { viewModel.goToNextWeek() },
                onResetWeek: { viewModel.resetToCurrentWeek() }
            )
            .padding(.bottom, 8)
            
            Divider().opacity(0.5)
            
            // List Area
            ScrollView {
                VStack(spacing: 8) {
                    if viewModel.filteredTasks.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 32))
                                .foregroundColor(.blue.opacity(0.5))
                            Text("All done for this day!")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                        }
                        .padding(.top, 50)
                    } else {
                        ForEach(viewModel.filteredTasks) { task in
                            TaskRow(task: task, viewModel: viewModel)
                        }
                    }
                }
                .padding(16)
            }
            
            Divider().opacity(0.5)
            
            // Input Area
            HStack(spacing: 12) {
                TextField("What's on your mind?", text: $newTaskTitle)
                    .textFieldStyle(PlainTextFieldStyle())
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color(NSColor.controlBackgroundColor).opacity(0.8))
                    .cornerRadius(10)
                    .onSubmit { addTask() }
                
                Button(action: addTask) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(!newTaskTitle.isEmpty ? .blue : .gray.opacity(0.3))
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(newTaskTitle.isEmpty)
                .animation(.easeInOut(duration: 0.2), value: newTaskTitle.isEmpty)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(NSColor.windowBackgroundColor).opacity(0.4))
        }
        .background(VisualEffectView(material: .popover, blendingMode: .behindWindow))
    }
    
    private func addTask() {
        guard !newTaskTitle.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let titleToSave = newTaskTitle
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            viewModel.addTask(title: titleToSave)
        }
        DispatchQueue.main.async {
            self.newTaskTitle = ""
        }
    }
}

struct SettingsView: View {
    @ObservedObject var viewModel: TrackerViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Settings")
                .font(.system(size: 16, weight: .bold, design: .rounded))
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Daily Reminder")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                
                DatePicker("Time", selection: $viewModel.reminderTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(CompactDatePickerStyle())
                    .labelsHidden()
                
                Text("You will receive a native push notification every day at this time to update your tracker.")
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundColor(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(20)
        .frame(width: 250)
    }
}

struct WeekCalendarView: View {
    @Binding var selectedDate: Date
    let todayDate: Date
    @Binding var weekOffset: Int
    var onPreviousWeek: () -> Void
    var onNextWeek: () -> Void
    var onResetWeek: () -> Void
    
    /// Whether we're viewing a week other than the current one
    private var isOffsetWeek: Bool { weekOffset != 0 }
    
    var body: some View {
        VStack(spacing: 6) {
            // Show month/year context label when viewing non-current week
            if isOffsetWeek {
                HStack {
                    Text(weekRangeLabel())
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            onResetWeek()
                        }
                    }) {
                        Text("Today")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundColor(.blue)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.blue.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.horizontal, 16)
            }
            
            // Week navigation row
            HStack(spacing: 6) {
                // Previous week arrow
                WeekNavButton(direction: .left) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        onPreviousWeek()
                    }
                }
                
                // Day cells
                HStack(spacing: 6) {
                    ForEach(getWeekDays(), id: \.self) { date in
                        let isSelected = isSameDay(date1: date, date2: selectedDate)
                        let isToday = isSameDay(date1: date, date2: todayDate)
                        
                        VStack(spacing: 4) {
                            Text(dayOfWeek(date: date))
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundColor(isSelected ? .white.opacity(0.9) : .secondary)
                            
                            Text(dayOfMonth(date: date))
                                .font(.system(size: 14, weight: isSelected ? .bold : .medium, design: .rounded))
                                .foregroundColor(isSelected ? .white : .primary)
                            
                            Circle()
                                .fill(isToday ? (isSelected ? Color.white : Color.blue) : Color.clear)
                                .frame(width: 4, height: 4)
                        }
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(isSelected ? Color.blue : Color(NSColor.controlBackgroundColor).opacity(0.5))
                                .shadow(color: isSelected ? Color.blue.opacity(0.3) : Color.clear, radius: 2, x: 0, y: 1)
                        )
                        .onTapGesture {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                selectedDate = date
                            }
                        }
                    }
                }
                
                // Next week arrow
                WeekNavButton(direction: .right) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        onNextWeek()
                    }
                }
            }
            .padding(.horizontal, 8)
        }
    }
    
    private func getWeekDays() -> [Date] {
        let calendar = Calendar.current
        // Start from todayDate, then offset by weekOffset weeks
        guard let offsetDate = calendar.date(byAdding: .weekOfYear, value: weekOffset, to: todayDate),
              let weekInterval = calendar.dateInterval(of: .weekOfYear, for: offsetDate) else { return [] }
        var days: [Date] = []
        for i in 0..<7 {
            if let date = calendar.date(byAdding: .day, value: i, to: weekInterval.start) {
                days.append(date)
            }
        }
        return days
    }
    
    /// Returns a label like "Mar 31 – Apr 6, 2026"
    private func weekRangeLabel() -> String {
        let days = getWeekDays()
        guard let first = days.first, let last = days.last else { return "" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        let yearFormatter = DateFormatter()
        yearFormatter.dateFormat = ", yyyy"
        return "\(formatter.string(from: first)) – \(formatter.string(from: last))\(yearFormatter.string(from: last))"
    }
    
    private func isSameDay(date1: Date, date2: Date) -> Bool {
        Calendar.current.isDate(date1, inSameDayAs: date2)
    }
    
    private func dayOfWeek(date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "E"
        return formatter.string(from: date).prefix(1).uppercased()
    }
    
    private func dayOfMonth(date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }
}

/// Polished navigation arrow button for week browsing
struct WeekNavButton: View {
    enum Direction {
        case left, right
        var iconName: String {
            switch self {
            case .left: return "chevron.left"
            case .right: return "chevron.right"
            }
        }
    }
    
    let direction: Direction
    let action: () -> Void
    @State private var isHovering = false
    @State private var isPressed = false
    
    var body: some View {
        Button(action: action) {
            Image(systemName: direction.iconName)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(isHovering ? .blue : .secondary)
                .frame(width: 26, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isHovering ? Color.blue.opacity(0.12) : Color(NSColor.controlBackgroundColor).opacity(0.4))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isHovering ? Color.blue.opacity(0.25) : Color.clear, lineWidth: 1)
                )
                .scaleEffect(isPressed ? 0.9 : 1.0)
                .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovering = hovering
            }
        }
    }
}

struct TaskRow: View {
    let task: TaskItem
    @ObservedObject var viewModel: TrackerViewModel
    @State private var isHovering = false
    @State private var isDeleting = false
    @State private var forwardOffset: CGFloat = 0
    @State private var forwardOpacity: Double = 1.0
    
    @State private var isEditing = false
    @State private var editedTitle = ""
    @FocusState private var isTextFieldFocused: Bool
    
    var body: some View {
        HStack(spacing: 10) {
            // Checkbox Custom UI
            Button(action: {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    viewModel.toggleTask(task)
                }
            }) {
                ZStack {
                    Circle()
                        .stroke(task.isCompleted ? Color.blue : Color.gray.opacity(0.4), lineWidth: 1.5)
                        .frame(width: 18, height: 18)
                    
                    if task.isCompleted {
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 12, height: 12)
                        Image(systemName: "checkmark")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .frame(width: 28, height: 28)
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            
            if isEditing {
                TextField("Edit task...", text: $editedTitle, onCommit: {
                    finishEditing()
                })
                .focused($isTextFieldFocused)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .textFieldStyle(PlainTextFieldStyle())
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.8))
                .cornerRadius(6)
                .onAppear {
                    isTextFieldFocused = true
                }
                .onChange(of: isTextFieldFocused) { focused in
                    if !focused {
                        finishEditing()
                    }
                }
            } else {
                Text(task.title)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .strikethrough(task.isCompleted, color: .secondary)
                    .foregroundColor(task.isCompleted ? .secondary : .primary)
                    .animation(.easeInOut, value: task.isCompleted)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        editedTitle = task.title
                        isEditing = true
                    }
            }
            
            Spacer()
            
            if isHovering {
                HStack(spacing: 8) {
                    Button(action: {
                        // Advanced Forward Animation logic
                        withAnimation(.easeIn(duration: 0.15)) {
                            forwardOffset = 30
                            forwardOpacity = 0
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            viewModel.copyTaskToNextDay(task)
                            // Snap back invisibly
                            withAnimation(.none) {
                                forwardOffset = -20
                            }
                            // Spring elegantly back to center
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                forwardOffset = 0
                                forwardOpacity = 1.0
                            }
                        }
                    }) {
                        Image(systemName: "arrow.right")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 24, height: 24)
                            .background(Color.blue.opacity(0.85))
                            .clipShape(Circle())
                            .offset(x: forwardOffset)
                            .opacity(forwardOpacity)
                    }
                    .buttonStyle(PlainButtonStyle())
                    
                    Button(action: {
                        // Smooth row-shrinking Delete Animation
                        withAnimation(.easeIn(duration: 0.2)) {
                            isDeleting = true
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                            withAnimation { viewModel.deleteTask(task) }
                        }
                    }) {
                        Image(systemName: "trash")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 24, height: 24)
                            .background(Color.red.opacity(0.85))
                            .clipShape(Circle())
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                .transition(.opacity)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color(NSColor.controlBackgroundColor).opacity(isHovering ? 0.8 : 0.5))
                .shadow(color: Color.black.opacity(isHovering ? 0.05 : 0.02), radius: 2, x: 0, y: 1)
        )
        .scaleEffect(isDeleting ? 0.8 : 1.0)
        .opacity(isDeleting ? 0.0 : 1.0)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                self.isHovering = hovering
            }
        }
    }
    
    private func finishEditing() {
        let newTitle = editedTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !newTitle.isEmpty && newTitle != task.title {
            viewModel.updateTaskTitle(task, newTitle: newTitle)
        }
        isEditing = false
    }
}

// Visual Effect View
struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode
    
    func makeNSView(context: Context) -> NSVisualEffectView {
        let visualEffectView = NSVisualEffectView()
        visualEffectView.material = material
        visualEffectView.blendingMode = blendingMode
        visualEffectView.state = .active
        return visualEffectView
    }

    func updateNSView(_ visualEffectView: NSVisualEffectView, context: Context) {
        visualEffectView.material = material
        visualEffectView.blendingMode = blendingMode
    }
}
