# How it works

No magic and nothing running in the background. The app just writes plain shell files.

## Files

| What | Where |
|---|---|
| Your shortcuts | `~/Library/Application Support/TerminalShortcuts/shortcuts.json` |
| Script for zsh and bash | `~/.terminal-shortcuts.sh` |
| Script for fish | `~/.config/fish/conf.d/terminal-shortcuts.fish` |

## Connecting a shell

**zsh and bash** get one line at the end of their config file
(`~/.zshrc` for zsh, `~/.bash_profile` for bash):

```bash
# Terminal Shortcuts app
[ -f "$HOME/.terminal-shortcuts.sh" ] && source "$HOME/.terminal-shortcuts.sh"
```

**fish** needs no change at all. fish loads everything in its `conf.d` folder by itself,
so the app just puts its file there.

The app never touches anything else in your config files. **Disconnect** in Settings
removes exactly that line again.

## What a shortcut turns into

Every shortcut becomes a small shell function:

```bash
# Open the current folder in Finder
here() {
  if [ $# -eq 0 ]; then
    open -a "/System/Library/CoreServices/Finder.app" .
  else
    open -a "/System/Library/CoreServices/Finder.app" "$@"
  fi
}
```

Functions instead of aliases means your shortcuts can take arguments and span several lines.

You can always see the code: each shortcut shows it in the editor,
and **View Script** in the toolbar shows the whole file for every shell.

## Safety checks

* Every change is checked with `zsh -n`, `bash -n` and `fish -n` before you open a new terminal, so a typo can't break your shell.
* Shortcuts with problems, like a missing app or a duplicate name, are left out of the script until you fix them.
* Before a config file is changed, a backup is saved next to it, for example `~/.zshrc.terminal-shortcuts-backup`.

Next: [FAQ](faq.md)
