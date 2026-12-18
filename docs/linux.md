# Use your shortcuts on Linux

Shelfie started because I kept losing track of my shortcuts between my work Mac and my own computer.
Lots of people have exactly that setup: a Mac at work, Linux at home. Shelfie only runs on a Mac,
but the file it writes is plain shell code, so your shortcuts can come with you.

## Copy them over

Everything Shelfie makes ends up in one file, `~/.shelfie.sh`. Copy it to your Linux machine,
for example with `scp`:

```bash
scp ~/.shelfie.sh you@your-linux-box:~/
```

A USB stick, a git repo with your dotfiles or a cloud folder works just as well.

## Load them

On Linux, add one line to `~/.bashrc` (or `~/.zshrc` if you use zsh):

```bash
[ -f "$HOME/.shelfie.sh" ] && source "$HOME/.shelfie.sh"
```

Open a new terminal and your shortcuts are there. Made changes on the Mac? Copy the file again.

## What works on Linux

| Kind | On Linux |
|---|---|
| **Run Command** | works, as long as the commands in it exist there |
| **Go to Folder** | works when the same folder exists. `~/Projects` is the same path on both |
| **Open in Finder** | opens the folder in your file manager instead |
| **Open in App** | Mac only. Typing it tells you so instead of failing quietly |

A few ideas use commands that only exist on a Mac, like `pbcopy`, `say` or `osascript`.
Those won't work on Linux. Everything built from `git`, `curl`, `grep`, `find` and friends does.

## Keep them in sync

Two easy ways to keep the Linux side up to date:

* **Dotfiles repo:** put `~/.shelfie.sh` in a git repo you already use for your dotfiles.
* **Export file:** **File › Export Shortcuts** saves your shortcuts as a file. That's handy for a second Mac,
  but for Linux you only need `~/.shelfie.sh`.

Next: [FAQ](faq.md)
