# Shortcuts, Spotlight and Siri

Your terminal shortcuts also show up in Apple's **Shortcuts** app. That means you can run them
without opening a terminal, chain them together, put them on a hotkey and hand their output to AI.

## The three actions

Search for "Terminal Shortcuts" in the Shortcuts app and you'll find:

| Action | What it does |
|---|---|
| **Run Terminal Shortcut** | Runs one of your shortcuts, just like clicking it in the menu bar |
| **Get Output of Terminal Shortcut** | Runs it quietly in the background and passes along everything it printed |
| **Add Terminal Shortcut** | Creates a new shortcut from a name and a command |

Every shortcut you make in the app appears in the list right away. No extra setup.

## Spotlight and Siri

Press ⌘ Space and type "Run projects" or just the app's name to see your shortcuts as actions.
You can also say things like:

* "Run update in Terminal Shortcuts"
* "Get shortcut output from Terminal Shortcuts"

## Ideas to try

**Explain what's going on.** Get Output of `ports`, then **Use Model** with
"Which apps are using my ports? Answer in one short list."

**Write your commit message.** Get Output of `gs` in your project folder, then **Use Model** with
"Write a short commit message for these changes", then **Copy to Clipboard**.

**Let AI make a shortcut.** **Ask for Text** "What should the shortcut do?", then **Use Model** with
"Write a single zsh command for this, nothing else", then **Add Terminal Shortcut** with that command.

**Start your day.** Run `projects`, Run `update`, then Get Output of `weather` and show it as a notification.

**One key for everything.** In the Shortcuts app open a shortcut's details and give it a keyboard
combination. Now ⌥⌘P can open your projects folder from anywhere.

The **Use Model** action needs a Mac with Apple Intelligence turned on.
Everything else works on any Mac with macOS 14 or newer.

## Good to know

* Get Output runs in your home folder unless you pick another one under **In Folder**.
* It stops after two minutes, so it's not meant for servers or anything that keeps running.
* Colors are removed from the output so it reads well as plain text.
* If you build the app yourself, the actions only show up when Xcode is installed. See [Contributing](contributing.md).

Next: [Shortcut types](shortcut-types.md)
