---
name: homebrew
description: Maintain and test Shelfie's Homebrew cask (Casks/shelfie.rb, the repo is its own tap) and the install flow users run. Use when the cask changes, after a release, or when someone reports a brew install problem.
---

# Homebrew

The cask lives in `Casks/shelfie.rb` in the main repo, so the repo itself is the tap.
There is no separate `homebrew-shelfie` repo on purpose (the owner wanted fewer things to maintain).

## What users run

```bash
brew tap zeaiso/shelfie https://github.com/zeaiso/shelfie
brew trust zeaiso/shelfie
brew install --cask shelfie
```

`brew trust` is needed because current Homebrew refuses casks from taps you haven't trusted
("Refusing to load cask ... from untrusted tap"). Keep all three lines wherever install is documented
(README and docs/getting-started.md). Updates: `brew upgrade --cask shelfie`.
The app's update checker detects a Homebrew install (Caskroom folder) and offers that command.

## The cask

* `version` and `sha256` are updated by `release.sh`. The URL points at the release **zip**, not the DMG.
* `depends_on macos: :sonoma` (macOS 14). Homebrew style wants this exact form.
* `zap` removes `~/.shelfie.sh`, the fish file, Application Support and the preferences plist.
  `brew uninstall` without `--zap` keeps the user's shortcuts.

## Testing a cask change before pushing

Tap the local checkout under a throwaway name (it must be committed, brew reads git):

```bash
brew tap shelfie-local/check "$PWD" && brew trust shelfie-local/check
brew style shelfie-local/check/shelfie
brew audit --cask --online --strict shelfie-local/check/shelfie
brew fetch --cask shelfie-local/check/shelfie
brew untrust shelfie-local/check; brew untap shelfie-local/check
```

## Testing the real flow after pushing

```bash
brew tap zeaiso/shelfie https://github.com/zeaiso/shelfie && brew trust zeaiso/shelfie
brew install --cask shelfie
plutil -extract CFBundleShortVersionString raw /Applications/Shelfie.app/Contents/Info.plist
spctl -a -vv /Applications/Shelfie.app
```

The owner uses their own build in `~/Applications`, so clean up afterwards:
`brew uninstall --cask shelfie; brew untrust zeaiso/shelfie; brew untap zeaiso/shelfie`
(plain uninstall, never `--zap`, which would delete their shortcuts).

## Later

Once Shelfie is well known (stars, users), it can go into the official homebrew/cask repo.
Then installing is just `brew install --cask shelfie`. Not before: Homebrew rejects unknown apps.
