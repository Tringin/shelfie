---
name: build-and-test
description: Build, run, install and test the Shelfie Mac app, and find where things live in the code. Use before changing Swift code, when asked to run or try the app, or when a build or test fails.
---

# Build and test Shelfie

## Commands

```bash
swift build                 # quick compile check
swift test                  # all tests (zsh and bash run for real, fish only if installed)
swift run                   # run from the package while developing
./build.sh                  # build Shelfie.app into build/
./build.sh install          # build and copy to ~/Applications
```

To try a change in the real app:

```bash
pkill -x Shelfie; ./build.sh install && open ~/Applications/Shelfie.app
```

## Two ways the app gets built

* **With Xcode** (normal case): `build.sh` builds `Shelfie.xcodeproj`. Only this registers the
  App Intents (actions for Apple's Shortcuts app, Spotlight and Siri). It finds Xcode by itself even when
  `xcode-select` points at the Command Line Tools.
* **Command Line Tools only**: builds the Swift package. Same app, without the Shortcuts actions.

Both use the same files in `Sources/Shelfie/`. If you add a Swift file, it is picked up by the package
automatically; check it also belongs to the Xcode target (the project uses the Sources folder).
If tests fail with an odd toolchain error, prefix with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.

## Where things are

| File | What's inside |
|---|---|
| `ShelfieApp.swift` | App start, menu commands (Check for Updates, New, Export, Import) |
| `ContentView.swift` | Sidebar with counts, status panel at the bottom, detail switching |
| `ShortcutEditor.swift`, `NewShortcutSheet.swift` | Editing and creating a shortcut |
| `ShortcutStore.swift` | Loading, saving, writing the scripts, refreshing `~/.shelfie.sh` on launch |
| `Shortcut.swift` | The model: name, kind (openApp, goToFolder, command), group, note |
| `ShellGenerator.swift` | Name validation and shell code (see the `shell-script` skill) |
| `ShellIntegration.swift` | Connecting zsh, bash and fish (one source line plus a backup) |
| `ShellScanner.swift` | "Found in Shell": reads existing aliases and functions |
| `Catalog.swift` | Ideas and hand written Terminal Basics (see `ideas-and-basics`) |
| `InstalledCommands.swift` | Every command in the login PATH, descriptions from `apropos`, manual pages from `man` |
| `LibraryViews.swift` | Ideas, Terminal Basics and Found in Shell lists and detail views |
| `Runner.swift` | Running shortcuts in Terminal or iTerm (menu bar, Run button) |
| `ShortcutsActions.swift` | App Intents: Run and Get Output (there is deliberately no "Add" action) |
| `UpdateChecker.swift` | Daily check of the latest GitHub release |
| `SettingsView.swift` | Settings and the `Prefs` keys |
| `Migration.swift` | Moves data from the old "Terminal Shortcuts" name |

Tests are in `Tests/ShelfieTests/`.

## Things to know

* The app can't screenshot its own window (glass sidebar renders blank), and `screencapture` needs the
  Screen Recording permission. For UI changes, build, install and ask the owner to look.
* Never touch the owner's real `~/.zshrc`, `~/.shelfie.sh` or shortcuts.json in tests. Tests use temp folders
  and their own `HOME`.
* The `ai-images/` and `demo-images/` folders hold the owner's reference images and are not part of the app.
