#!/bin/bash
# Builds "Terminal Shortcuts.app" into ./build. Pass "install" to also copy it to ~/Applications.
#
# With Xcode installed it builds the Xcode project, which also registers the actions for the
# Shortcuts app, Spotlight and Siri. With only the Command Line Tools it builds the Swift package:
# the app works the same, just without those actions.
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Terminal Shortcuts.app"
rm -rf "$APP"
mkdir -p build

# Use Xcode even when the Command Line Tools are the selected developer folder.
XCODE_DIR=""
if [[ -n "${DEVELOPER_DIR:-}" && -x "$DEVELOPER_DIR/usr/bin/xcodebuild" ]]; then
  XCODE_DIR="$DEVELOPER_DIR"
elif [[ "$(xcode-select -p 2>/dev/null)" == *Xcode*.app* ]]; then
  XCODE_DIR="$(xcode-select -p)"
else
  for candidate in /Applications/Xcode.app /Applications/Xcode*.app; do
    if [[ -x "$candidate/Contents/Developer/usr/bin/xcodebuild" ]]; then
      XCODE_DIR="$candidate/Contents/Developer"
      break
    fi
  done
fi

if [[ -n "$XCODE_DIR" ]]; then
  echo "Building with Xcode (Shortcuts actions included)"
  DEVELOPER_DIR="$XCODE_DIR" xcodebuild -project TerminalShortcuts.xcodeproj -scheme TerminalShortcuts \
    -configuration Release -derivedDataPath build/DerivedData -quiet build
  cp -R build/DerivedData/Build/Products/Release/TerminalShortcuts.app "$APP"
else
  echo "Building with the Command Line Tools (install Xcode to get the Shortcuts actions)"
  swift build -c release
  mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
  cp "$(swift build -c release --show-bin-path)/TerminalShortcuts" "$APP/Contents/MacOS/"
  cp Support/Info.plist "$APP/Contents/"
fi

[ -f Support/AppIcon.icns ] && cp Support/AppIcon.icns "$APP/Contents/Resources/"
codesign --force --sign - "$APP" >/dev/null 2>&1 || true
echo "Built: $PWD/$APP"

if [[ "${1:-}" == "install" || "${1:-}" == "--install" ]]; then
  mkdir -p "$HOME/Applications"
  rm -rf "$HOME/Applications/Terminal Shortcuts.app"
  cp -R "$APP" "$HOME/Applications/"
  echo "Installed: $HOME/Applications/Terminal Shortcuts.app"
fi
