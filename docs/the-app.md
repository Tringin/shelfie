# The app

## My Shortcuts

Everything you made, in one list. Click one to change it on the right.
Turn it off with the switch, duplicate it with ⌘D, or drag to reorder.

Each shortcut shows the exact code it creates, so you always know what happens when you type it.

**Run** in the toolbar tries a shortcut right away, without typing it.

### Groups

Keep things tidy with groups like *Git*, *Work* or *Network*. Set a group in the editor, or right click
a shortcut and pick **Move to Group**. Right click a group's title to rename or remove it.
Shortcuts you add from Ideas land in their topic's group automatically.

## Ideas

Shortcuts people use all the time, many of them inspired by popular dotfiles on GitHub, sorted by topic:

| Topic | For example |
|---|---|
| Folders | one for every folder in your home folder, plus `up 2`, `mkcd new-folder`, `cdf`, `ff invoice`, `search "TODO"`, `backup .env`, `extract file.zip` |
| Finder | `here`, `reveal file.txt`, `showhidden`, `hidedesktop`, `cleanup` |
| Clipboard | `copypath`, `copyssh`, `pasteto notes.txt`, `password`, `uuid`, `json` |
| System | `update`, `reload`, `path`, `awake`, `topmem`, `disk`, `flushdns` |
| Network | `myip`, `ports`, `killport 3000`, `httpcode`, `dns`, `ssl apple.com` |
| Git | `gs`, `gac "fix typo"`, `gpush`, `glog`, `gclean`, `groot`, `gopen`, `clone` |
| Development | `serve`, `venv`, `epoch`, `cheat tar`, `art`, `nr`, `dco`, `dps` |
| Everyday | `note call the dentist`, `calc "19.99 * 3"`, `timer 25`, `notify`, `define`, `google`, `darkmode` |

The folder ideas aren't a fixed list. The app looks at the folders you actually have
(like Projects, Developer or Code) and suggests a shortcut for each one.

Click **Add** and it's yours. After that you can rename or change it however you like.

## Terminal Basics

A cheat sheet for things that already work, no setup needed:

* **Everyday commands** every terminal knows, on Mac and Linux: `ls -la`, `cd ..`, `mkdir`, `cp`, `mv`,
  `rm`, `grep`, `find`, `tail -f`, `chmod`, `ps`, `kill`, `tar`, `curl`, `ssh` and more
* **Mac only commands** like `open`, `pbcopy`, `caffeinate`, `say`, `mdfind` and `networkQuality`,
* Every command comes with examples you can copy. **Open Manual** shows its full manual page
  (the same as typing `man ls`). The **+** next to an example turns it into one of your own shortcuts.
* **Keyboard tricks** like Ctrl+R to search old commands, Ctrl+A and Ctrl+E to jump around the line,
  or `!!` to repeat the last command.
* **Everything installed on your Mac.** Below the basics, Shelfie lists every command it finds on your Mac,
  read live from the folders your shell looks in, and grouped by where it came from: macOS, Homebrew or
  somewhere else. Click one and Shelfie reads its manual page for you: **How to use it** and **What it does**,
  in plain text. Commands without a manual are mostly helpers macOS runs by itself, so they're hidden
  unless you switch them on. Install something new and it shows up the next time you open Shelfie.

## Found in Shell

The app looks through your shell files (`~/.zshrc`, `~/.bashrc`, `~/.bash_profile`,
fish config, Oh My Zsh custom files and more) and lists every alias and function it finds,
with the file and line it came from.

**Import** copies one into My Shortcuts, **Import All** takes everything at once.
Your files are left untouched. Once you're happy, you can remove the old lines yourself.

## Menu bar

Turn it on in **Settings**. The menu bar icon lists all your shortcuts, sorted into your groups.
Click one to run it:

| Kind | What happens |
|---|---|
| Open in App | the app opens |
| Go to Folder | the folder opens in a new terminal window, in Finder, or both |
| Run Command | a new terminal window opens and runs it |

The first time, macOS asks if Shelfie may control your terminal app. Say OK.
Prefer copying the name instead? Change that in Settings.

If you like, hide the Dock icon so the app only lives in the menu bar.

## Settings

Open with ⌘,

* **Shells:** connect or disconnect zsh, bash and fish
* **Running shortcuts:** run them in Terminal or iTerm
* **Menu bar:** show the menu bar icon, choose what a click does, hide the Dock icon
* **Your shortcuts:** export them to a file, import them on another Mac

Next: [Shortcuts, Spotlight and Siri](shortcuts-app.md)
