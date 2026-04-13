# Daily Tracker

A modern, highly polished macOS native daily task tracker written purely in Swift and SwiftUI. Designed to operate seamlessly as both a Menu Bar utility and a standard desktop application.

## Showcase

![Demo](showcase/demo.png)

## Features

- **Native macOS Interface**: Built with raw SwiftUI and AppKit, utilizing `NSVisualEffectView` for glassmorphism and `SMAppService` for automatic login startup.
- **Markdown File Storage**: Tasks are persisted as human-readable markdown files at `~/DailyTracker/{year}/{month}/{month_day}.md` (e.g. `~/DailyTracker/2026/apr/apr_13.md`). Each file is a standard checklist you can read or edit in any text editor.
- **Week Navigation**: Browse past and future weeks using polished chevron arrows. A contextual "Today" button appears to quickly jump back to the current week.
- **Gamified Streaks 🔥**: Real-time streak tracking analyzes your task completion history and displays a glowing flame counter for consecutive completed days.
- **Local Push Notifications**: Daily reminder system via `UNUserNotificationCenter` with customizable time via the Settings gear. Requires ad-hoc code signing (handled by build script).
- **Micro-Interaction Animations**: Custom SF Symbol scaling, click-to-edit with `@FocusState`, spring-physics row forwarding, delete shrink animations, and hover effects.

## File Structure

```
~/DailyTracker/
├── 2026/
│   ├── apr/
│   │   ├── apr_12.md
│   │   └── apr_13.md
│   └── mar/
│       ├── mar_30.md
│       └── mar_31.md
└── ...
```

Each day file looks like:

```markdown
# Tasks for April 13, 2026

- [x] Completed task
- [ ] Pending task
```

## Project Structure

```
DailyTracker/
├── Sources/
│   ├── DailyTrackerApp.swift       # App entry point, AppDelegate for notifications
│   ├── Models/
│   │   ├── MarkdownStorage.swift   # File I/O for markdown task persistence
│   │   └── TrackerViewModel.swift  # Core logic, state management, streaks
│   └── Views/
│       └── TrackerView.swift       # All UI components (calendar, tasks, settings)
├── Info.plist
├── build.sh                        # Compile + ad-hoc code sign
└── README.md
```

## Build & Run

Compiles with native `swiftc` — no Xcode project required.

```bash
# Build the app
./build.sh

# Run it
open DailyTracker.app
```

The build script compiles with `-O` optimization, creates the `.app` bundle, and ad-hoc code signs it (required for notifications).

## Data Migration

If you have existing task data from the previous UserDefaults-based storage, it will be **automatically migrated** to markdown files on first launch. The UserDefaults key is cleared after successful migration.

## Deletion Policy

- **Clear Day** removes only the specific day's `.md` file
- Month folders and year folders are **never deleted** by the app

## Requirements

- macOS 13.0+
- Swift 5+
