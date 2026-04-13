#!/bin/bash
set -e

APP_NAME="DailyTracker"
APP_DIR="$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "Building $APP_NAME..."

# Clean old build
rm -rf "$APP_DIR"

# Create Bundle structure
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

# Copy Info.plist
cp Info.plist "$CONTENTS_DIR/Info.plist"

# Compile Swift files
swiftc -swift-version 5 -O -parse-as-library \
  -target arm64-apple-macosx13.0 \
  -sdk $(xcrun --show-sdk-path --sdk macosx) \
  Sources/DailyTrackerApp.swift \
  Sources/Models/MarkdownStorage.swift \
  Sources/Models/TrackerViewModel.swift \
  Sources/Views/TrackerView.swift \
  -o "$MACOS_DIR/$APP_NAME"

# Ad-hoc code sign (required for notifications to work)
codesign --force --sign - "$APP_DIR"

echo "Build complete. $APP_DIR created."
