#!/bin/bash
# Builds "Terminal Shortcuts.app" into ./build. Pass "install" to also copy it to ~/Applications.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="build/Terminal Shortcuts.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/TerminalShortcuts" "$APP/Contents/MacOS/"
cp Support/Info.plist "$APP/Contents/"
[ -f Support/AppIcon.icns ] && cp Support/AppIcon.icns "$APP/Contents/Resources/"
codesign --force --sign - "$APP" >/dev/null 2>&1 || true
echo "Built: $PWD/$APP"

if [[ "${1:-}" == "install" || "${1:-}" == "--install" ]]; then
  mkdir -p "$HOME/Applications"
  rm -rf "$HOME/Applications/Terminal Shortcuts.app"
  cp -R "$APP" "$HOME/Applications/"
  echo "Installed: $HOME/Applications/Terminal Shortcuts.app"
fi
