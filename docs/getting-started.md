# Getting started

## What you need

* macOS 14 Sonoma or newer
* Xcode, or just the Command Line Tools: `xcode-select --install`

## Install

```bash
git clone https://github.com/zeaiso/TerminalShortcuts.git
cd TerminalShortcuts
./build.sh install
```

This builds the app and puts it in `~/Applications`.

## Connect it to your terminal

Open the app. At the bottom of the sidebar you'll see **Add to ~/.zshrc**.
Click it once and confirm. The app adds a single line to your `~/.zshrc` and keeps a backup.

You only do this once.

## Your first shortcut

1. Press **⌘N**
2. Give it a name, for example `projects`
3. Pick **Go to Folder** and choose your projects folder
4. Open a new terminal tab and type `projects`

You're in your projects folder. That's it.

## Handy keys

| Keys | What it does |
|---|---|
| ⌘N | New shortcut |
| ⌘D | Duplicate shortcut |
| ⌫ | Delete shortcut |

Next: [Shortcut types](shortcut-types.md)
