# Contributing

Ideas, bug reports and pull requests are welcome.

## Build from source

```bash
swift run           # run while developing
./build.sh          # build the app into build/
./build.sh install  # build and copy to ~/Applications
```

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
| `ShellIntegration.swift` | Connects and disconnects zsh, bash and fish |
| `SettingsView.swift` | Settings window |
| `Runner.swift` | Runs shortcuts in Terminal or iTerm |
| `ShortcutsActions.swift` | The actions for the Shortcuts app, Spotlight and Siri |

All in `Sources/Shelfie/`.

## Making a release

```bash
./release.sh 1.0.0
```

This builds a universal app, signs it with your Developer ID, has Apple notarize it and puts
`Shelfie-1.0.0.dmg` and `Shelfie-1.0.0.zip` into `dist/`. Upload both to a new GitHub release.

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
