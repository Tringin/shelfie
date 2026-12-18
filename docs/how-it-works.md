# How it works

No magic and nothing running in the background. The app just writes a plain shell file.

## Files

| What | Where |
|---|---|
| Your shortcuts | `~/Library/Application Support/TerminalShortcuts/shortcuts.json` |
| The generated script | `~/.terminal-shortcuts.zsh` |
| The one line that loads it | `~/.zshrc` |

## The line in your .zshrc

```bash
[ -f "$HOME/.terminal-shortcuts.zsh" ] && source "$HOME/.terminal-shortcuts.zsh"
```

The app never touches anything else in your `.zshrc`.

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
and **View Script** in the toolbar shows the whole file.

## Safety checks

* Every change is checked with `zsh -n` before you open a new terminal, so a typo can't break your shell.
* Shortcuts with problems, like a missing app or a duplicate name, are left out of the script until you fix them.
* Before the line is added to `~/.zshrc`, a backup is saved as `~/.zshrc.terminal-shortcuts-backup`.

Next: [FAQ](faq.md)
