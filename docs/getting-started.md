# Getting started

## Install

With [Homebrew](https://brew.sh):

```bash
brew tap zeaiso/shelfie https://github.com/zeaiso/shelfie
brew trust zeaiso/shelfie
brew install --cask shelfie
```

Homebrew asks you to trust a tap once before it installs anything from outside its own list. That's what the second line does.

Or download it yourself:

1. Download the **Shelfie .dmg** file from the [latest release](https://github.com/zeaiso/shelfie/releases/latest)
2. Open it and drag **Shelfie** into **Applications**
3. Open Shelfie from your Applications folder or with Spotlight

You need macOS 14 Sonoma or newer. The app is signed and checked by Apple, so it opens right away.

### Build it yourself

With Xcode, or just the Command Line Tools (`xcode-select --install`):

```bash
git clone https://github.com/zeaiso/shelfie.git
cd shelfie
./build.sh install
```

This builds the app and puts it in `~/Applications`.
With only the Command Line Tools the app works the same, just without the actions for the Shortcuts app.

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
