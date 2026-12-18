# FAQ

### I made a shortcut but my terminal doesn't know it

New terminal tabs load it automatically. In a tab that was already open, run:

```bash
source ~/.zshrc
```

There's a button for this at the bottom of the sidebar that copies the right command for your shell.

### Does it work with bash and fish?

Yes. Connect them in **Settings**. You can connect several shells at once.

One thing to know for fish: **Run Command** shortcuts are written in zsh syntax,
so fish hands them to zsh. That works for almost everything, but a command that changes
the folder (`cd`) can't change the folder of your fish session. Use **Go to Folder** for that.

### Can I edit the generated scripts by hand?

Better not. The app rewrites them on every change. Edit your shortcuts in the app instead.

### Will it mess with my existing aliases?

No. It only adds one line to your config file. If one of your shortcuts has the same name
as an existing alias, the shortcut wins. Want to move your old aliases into the app?
Look at **Found in Shell**.

### How do I move my shortcuts to another Mac?

**File → Export Shortcuts** saves them to a file. On the other Mac use **File → Import Shortcuts**.
Shortcuts you already have there are skipped.

### How do I uninstall it?

1. In **Settings**, disconnect every shell
2. Delete the app
3. Delete `~/.terminal-shortcuts.sh`
4. Delete `~/Library/Application Support/TerminalShortcuts`

### Are there similar apps?

Yes, worth a look:

* [AliasGUI](https://github.com/Gary-zy/AliasGUI)
* [aliaser](https://github.com/zerdicorp/aliaser)
* [Aliasly](https://github.com/khotcholava/aliasly)
* [am](https://github.com/navio/am) for the command line

This one focuses on opening folders in your apps, ready made ideas, staying small and native,
and keeping your dotfiles clean.
