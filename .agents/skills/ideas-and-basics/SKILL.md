---
name: ideas-and-basics
description: Add or change ready made shortcuts (Ideas) and hand written Terminal Basics entries in Sources/Shelfie/Catalog.swift, and understand the live installed-commands list. Use when asked for new example shortcuts, commands or keyboard tricks.
---

# Ideas and Terminal Basics

Everything hand written lives in `Sources/Shelfie/Catalog.swift`.

## What comes from where

| Tab | Source |
|---|---|
| Ideas | `Catalog.ideas` (hand written) plus one "Go to Folder" idea per folder found in the user's home (`folderIdeas()`), nothing hardcoded about folders |
| Terminal Basics, top | `Catalog.basics`: hand written explanations and examples (unix, Mac only commands, keyboard tricks) |
| Terminal Basics, below | `InstalledCommands`: every command in the user's login PATH, read live on launch. Descriptions from `apropos -s 1:8 .`, the detail view reads `man` for "How to use it" and "What it does". Commands without a manual and noise (DTrace `.d` scripts, versioned copies like `cpan5.34`) are hidden behind a switch |

Sidebar counts are computed, never typed in.

## Adding an idea

```swift
Idea("Git", "gs", .command, "git status -sb",
     summary: "Short git status", usage: "gs"),
Idea("Folders", "projects", .goToFolder, "~/Projects", summary: "Jump into my projects"),
Idea("System", "update", .command, "brew update && brew upgrade",
     summary: "Update everything installed with Homebrew", requires: "Homebrew"),
```

* Category is the topic and becomes the shortcut's group: Folders, Finder, Git, Network, System,
  Clipboard, Development, Everyday.
* `summary` is shown in the list and used as the note. `usage` shows how to type it with arguments.
* `requires:` names a tool that must be installed (for example "Homebrew").
* Use `"$1"` or `"$@"` for arguments and quote paths. Multi line commands are fine.

Before adding, check the name doesn't hide a real command:

```bash
for n in newname; do zsh -c "whence -p $n"; done     # must print nothing
```

Avoid names of built-ins and common tools (`dc` would hide a macOS command, that's why Docker is `dco`).
Don't name a specific editor in ideas. Then run `swift test`: it checks every idea has a valid, unique name
and that the whole ideas script passes `zsh -n` and `bash -n`. Run new commands once for real in a temp
folder, in zsh and bash, unless they change system state (sleep, dark mode, mute).

## Adding a basic

```swift
unix("du", "See how much space folders use.", [
    ("du -sh *", "size of everything here"),
]),
cmd("caffeinate", "Keep the Mac awake.", [("caffeinate -t 3600", "for one hour")]),
key("Ctrl + A", "Jump to the start of the line."),
```

`unix` works on Mac and Linux, `cmd` is Mac only, `key` is a keyboard trick (no manual button).
A hand written basic automatically replaces the same command in the installed list.
