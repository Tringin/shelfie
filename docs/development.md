# Contributing

Ideas, bug reports and pull requests are welcome.

## Build from source

```bash
swift run           # run while developing
./build.sh          # build the app into build/
./build.sh install  # build and copy to ~/Applications
swift test          # run the tests
```

The tests run the generated scripts for real in zsh and bash (and fish, if it's installed),
so a change that would break someone's shell shows up right away.

With Xcode installed, `build.sh` builds `Shelfie.xcodeproj`, which also registers the
actions for the Shortcuts app, Spotlight and Siri. You can open that project in Xcode too.
With only the Command Line Tools it builds the Swift package instead: the app works the same,
just without those actions. Both use the same files in `Sources/Shelfie`.

## Where things are

| File | What's inside |
|---|---|
| `ShelfieApp.swift` | App start and menu commands |
| `ContentView.swift` | Sidebar, status panel, script preview |
| `ShortcutEditor.swift` | The editor on the right |
| `ShortcutStore.swift` | Saving, loading and the `.zshrc` setup |
| `ShellGenerator.swift` | Checks names and turns shortcuts into shell code |
| `Shortcut.swift` | The shortcut model |
| `LibraryViews.swift` | The Ideas, Terminal Basics and Found in Shell tabs |
| `Catalog.swift` | All ideas and basics, easy to add more |
| `ShellScanner.swift` | Finds aliases and functions in shell files |
| `InstalledCommands.swift` | Lists every command on the Mac, with descriptions from the manual pages |
| `ShellIntegration.swift` | Connects and disconnects zsh, bash and fish |
| `SettingsView.swift` | Settings window |
| `Runner.swift` | Runs shortcuts in Terminal or iTerm |
| `ShortcutsActions.swift` | The actions for the Shortcuts app, Spotlight and Siri |
| `UpdateChecker.swift` | Looks for a newer release on GitHub |

The Homebrew cask lives in `Casks/shelfie.rb`, so this repo is its own Homebrew tap.

All in `Sources/Shelfie/`.

## Making a release

```bash
./release.sh 1.0.0
```

This builds a universal app, signs it with your Developer ID, has Apple notarize it and puts
`Shelfie-1.0.0.dmg` and `Shelfie-1.0.0.zip` into `dist/`. Upload both to a new GitHub release.

The script also points the Homebrew cask in `Casks/shelfie.rb` at the new version.
Commit and push it once the GitHub release is up, so `brew upgrade` finds the new version.

You need a **Developer ID Application** certificate (Xcode, Settings, Accounts, Manage Certificates)
and notary credentials stored once:

```bash
xcrun notarytool store-credentials shelfie --apple-id you@example.com --team-id YOURTEAMID
```

## Easy first contribution

Know a shortcut everyone should have? Add it to `ideas` in `Catalog.swift`.
A handy macOS command or keyboard trick? Add it to `basics` in the same file.

## Got an idea?

Open an issue and tell us what would make your terminal life easier.
