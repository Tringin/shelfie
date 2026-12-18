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

Open the app. At the bottom of the sidebar you'll see **Connect zsh**
(or whatever your shell is). Click it once. The app adds a single line to your
shell config and keeps a backup.

You only do this once. Using bash or fish too? Connect them in **Settings** (⌘,).

## Your first shortcut

1. Press **⌘N** and choose **Go to Folder**
2. Click **Choose…** and pick your projects folder. The name `projects` is filled in for you
3. Open a new terminal tab and type `projects`

You're in your projects folder. That's it.

## Handy keys

| Keys | What it does |
|---|---|
| ⌘N | New shortcut |
| ⌘D | Duplicate shortcut |
| ⌫ | Delete shortcut |
| ⌘1 to ⌘4 | Switch tabs |
| ⇧⌘I / ⇧⌘E | Import / export shortcuts |
| ⌘, | Settings |

Next: [The app](the-app.md)
