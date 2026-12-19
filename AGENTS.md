# AGENTS.md

Shelfie is a macOS 14+ SwiftUI app (Swift package, no dependencies). It saves the user's shortcuts and turns them into shell functions. File map, build and release details: `docs/development.md`.

## Commands

- `swift test`: run all tests. The tests run generated scripts in real zsh, bash and fish.
- `swift test --filter ShellGeneratorTests/<testName>`: run one test.
- `swift run`: start the app.
- `./build.sh`: build `build/Shelfie.app`.

## Workflow

1. Start from an issue. Change only what the issue asks.
2. Branch from `main`: `fix/<topic>` or `feat/<topic>`. Never commit to `main` directly.
3. Run `swift test` before every commit. Don't commit with failing tests.
4. One logical change per commit. Format: `type(scope): summary` in lowercase, for example `fix(app): …`, `feat(script): …`, `test: …`, `docs: …`, `build: …`. Add a short body in plain words that explains why.
5. Stage files by name. Never commit `build/`, `dist/`, `.build/` or screenshots.
6. Open a PR with `Closes #<n>`, what changed and the `swift test` result.
7. Only the owner merges and releases. Don't touch `release.sh`, `Casks/` or version numbers.

## Safety rules

Shelfie writes files on the user's Mac. A bug can break their terminal or delete their data.

- Never overwrite `~/Library/Application Support/Shelfie/shortcuts.json` with less data than was loaded.
- Write `~/.shelfie.sh` and the fish file only after the syntax check passes.
- Never run user or Shortcuts-app input as shell code. Pass it as separate arguments.
- In `.zshrc` / `.bash_profile`, touch only the one `source` line. Follow symlinks.
- When generator output changes, add a test in `Tests/ShelfieTests` that runs it in a real shell.

## Style

- Match the code around you. Don't reformat files you don't change.
- UI text and docs: short, plain English sentences.
