# Shortcut types

There are three kinds. You pick one when you create a shortcut with **⌘N** or **+**.

## Open in App

Opens the current folder, or whatever you pass to it, in an app.

```bash
here             # opens the current folder in Finder
here notes.txt   # opens that file
```

The app suggests editors and tools it finds on your Mac, or you choose any app yourself.
Turn off **Open the current folder when used without arguments** if you only want it to open what you pass.

## Go to Folder

Jumps into a folder you use a lot.

```bash
projects    # same as cd ~/Projects
downloads   # same as cd ~/Downloads
```

Choose what happens when you type it:

| Option | What happens |
|---|---|
| Go there in the terminal | you're now in that folder |
| Open in Finder | a Finder window opens with that folder |
| Both | you're in the folder and Finder shows it too |

## Run Command

Anything you would type in the terminal, even several lines.

| Name | Command | What it does |
|---|---|---|
| `update` | `brew update && brew upgrade` | updates your Homebrew apps |
| `myip` | `curl -s https://ifconfig.me` | shows your public IP |
| `ports` | `lsof -iTCP -sTCP:LISTEN -n -P` | shows which apps use which ports |
| `serve` | `python3 -m http.server "${1:-8000}"` | web server for the current folder |
| `hidden` | `defaults write com.apple.finder AppleShowAllFiles -bool true && killall Finder` | shows hidden files in Finder |

With `serve`, you can type `serve` for port 8000 or `serve 3000` for another port.

Arguments you pass are available like in any shell function:

| Write | Means |
|---|---|
| `$1`, `$2` | first, second argument |
| `"$@"` | all arguments, each kept separate |
| `"$*"` | all arguments as one piece of text |

## Good to know

* **Names** can use letters, numbers, `_`, `.` and `-` and must start with a letter.
* The app **warns you** if a name would hide a command that already exists on your Mac.
* **Turn shortcuts off** with the switch instead of deleting them.
* Add a **note** to remember why you made it. It shows up as a comment in the script too.

Next: [How it works](how-it-works.md)
