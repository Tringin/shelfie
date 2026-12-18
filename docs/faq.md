# FAQ

### I made a shortcut but my terminal doesn't know it

New terminal tabs load it automatically. In a tab that was already open, run:

```bash
source ~/.zshrc
```

There's a copy button for this at the bottom of the sidebar.

### Does it work with bash or fish?

Right now it's made for zsh, the default shell on macOS. bash and fish support are on the wishlist.

### Can I edit `~/.terminal-shortcuts.zsh` by hand?

Better not. The app rewrites it on every change. Edit your shortcuts in the app instead.

### Will it mess with my existing aliases?

No. It only adds one line to `~/.zshrc`. If one of your shortcuts has the same name as an
existing alias, the shortcut wins.

### How do I uninstall it?

1. Delete the app
2. Remove the line with `.terminal-shortcuts.zsh` from `~/.zshrc`
3. Delete `~/.terminal-shortcuts.zsh`
4. Delete `~/Library/Application Support/TerminalShortcuts`

### Are there similar apps?

Yes, worth a look:

* [AliasGUI](https://github.com/Gary-zy/AliasGUI)
* [aliaser](https://github.com/zerdicorp/aliaser)
* [Aliasly](https://github.com/khotcholava/aliasly)
* [am](https://github.com/navio/am) for the command line

This one focuses on opening folders in your apps, staying small and native,
and keeping your dotfiles clean.
