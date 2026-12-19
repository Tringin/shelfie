---
name: shell-script
description: Change how Shelfie turns shortcuts into shell code (ShellGenerator.swift), keep the generated ~/.shelfie.sh safe for zsh, bash, fish and Linux, and test it. Use for any change to generated code, validation, or shell connection.
---

# The generated shell code

`ShellGenerator.swift` turns each shortcut into a function. The app writes the whole file on every
change and on launch when it's outdated, so a new version reaches users' terminals right away.

```sh
# Jump into my projects
unalias projects 2>/dev/null
projects() {
  cd "$HOME"/"Projects" || return
}
```

## Safety rules

* **Never replace a command the user owns.** Shelfie only defines functions named after the user's shortcuts,
  plus its own private helper `_shelfie_open`. An earlier version redefined `open` on Linux; that was wrong.
* `_shelfie_open` uses `command open` on macOS (`$OSTYPE` darwin) and `xdg-open` elsewhere.
  "Open in App" says it only works on a Mac when used on Linux. Everything that opens things goes through it.
* Validation (`validate`) refuses shell keywords and essential commands (cd, ls, rm, open, ...), duplicate
  names and bad characters, and warns when a name hides an existing command in PATH.
* Quote everything with `quote()`: `~/` becomes `"$HOME"/`, and `"`, `$`, backslash and backtick are escaped.
* The fish script uses `fishQuote` and is Mac only. fish runs Run Command shortcuts through zsh, so a `cd`
  inside them can't move the fish session.
* Connecting a shell adds one `source` line to its config after making a `.shelfie-backup` copy.
  Disconnecting removes exactly that line. fish needs no config change (conf.d).

## Testing

`Tests/ShelfieTests/ShellGeneratorTests.swift` sources the generated file in real zsh and bash with a
temporary `HOME`. It covers odd folder names, arguments, multi line commands, alias replacement,
the Linux fallback (fake `xdg-open` on PATH, `OSTYPE=linux-gnu`) and that `open` is never replaced.
Add a test for every behavior change, then `swift test`. Never test against the owner's real `~/.shelfie.sh`
or shell config.

After installing a build, a quick real check:

```bash
zsh -n ~/.shelfie.sh && bash -n ~/.shelfie.sh && zsh -ic 'type open | head -1'
```
