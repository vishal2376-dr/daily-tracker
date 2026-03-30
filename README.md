# Daily Tracker

A modern, highly polished macOS native daily task tracker written purely in Swift and SwiftUI. Designed to operate seamlessly as both a Menu Bar utility and a standard resilient desktop application.

## Features

- **Native macOS Interface**: Built natively with raw SwiftUI and AppKit visuals, utilizing `NSVisualEffectView` for beautiful glassmorphism and Apple's strict `ServiceManagement` APIs (`SMAppService`) for automatic startup on login.
- **Dynamic Multi-Day Calendar**: Navigate between individual days with a horizontal, responsive segmented row. Deeply integrated with `NSCalendarDayChanged` and `NSWorkspace.didWakeNotification` to guarantee the UI constantly springs to the literal mathematical "Today" at exactly midnight without refreshing.
- **Gamified Streaks 🔥**: Analyzes your task completion history in real-time. Automatically pops up a glowing flame indicator in the application header tracking how many consecutive, completed days you've currently conquered!
- **Local Push Notifications**: Seamless background reminder system synchronized natively via Apple's `.daily` repeating `UserNotifications`. Completely customizable timeframe via the built-in Settings gear.
- **Micro-Interaction Animations**: Features custom SF Symbol scaling logic, native Double/Single Click-To-Edit behavior utilizing `@FocusState`, buttery smooth delete shrinking routines, and delightful spring-physics row forwarding!

## Build & Release

Daily Tracker compiles purely with native `swiftc` compiler optimization (`-O`)—completely bypassing the necessity for heavy Xcode `.xcodeproj` configurations. 

To safely compile a highly optimized release build `.app` file directly into your filesystem, simply execute the included shell configuration:

```bash
./build.sh
```

## Requirements
- macOS 13.0 or higher
- Swift 5+
