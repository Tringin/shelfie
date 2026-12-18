# Contributing

Ideas, bug reports and pull requests are welcome.

## Build from source

```bash
swift run           # run while developing
./build.sh          # build the app into build/
./build.sh install  # build and copy to ~/Applications
```

No Xcode project needed, the Command Line Tools are enough.

## Where things are

| File | What's inside |
|---|---|
| `TerminalShortcutsApp.swift` | App start and menu commands |
| `ContentView.swift` | Sidebar, status panel, script preview |
| `ShortcutEditor.swift` | The editor on the right |
| `ShortcutStore.swift` | Saving, loading and the `.zshrc` setup |
| `ShellGenerator.swift` | Checks names and turns shortcuts into shell code |
| `Shortcut.swift` | The shortcut model |

All in `Sources/TerminalShortcuts/`.

## Wishlist

* Import existing aliases from `~/.zshrc`
* bash and fish support
* Menu bar mode
* Export and import to share shortcuts between Macs
