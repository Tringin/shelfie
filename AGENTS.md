# AGENTS.md

Shelfie is a macOS 14+ SwiftUI app (Swift package, no dependencies). It saves the user's shortcuts and turns them into shell functions. File map, build and release details: `docs/development.md`.

## Commands

- `swift test`: run all tests. The tests run generated scripts in real zsh, bash and fish.
- `swift test --filter ShellGeneratorTests/<testName>`: run one test.
- `swift run`: start the app.
- `./build.sh`: build `build/Shelfie.app`.

## Workflow

1. Start from an issue. Change only what the issue asks.
2. Branch from `main`: `fix/<topic>`, `feat/<topic>` or `docs/<topic>`. Never commit to `main` directly.
3. Run `swift test` before every commit. Don't commit with failing tests.
4. One logical change per commit. Format: `type(scope): summary` in lowercase, for example `fix(app): …`, `feat(script): …`, `test: …`, `docs: …`, `build: …`. Scopes in use: `app`, `script`, `basics`, `ideas`, `editor`, `shortcuts`, `site`. Add a short body in plain words that explains why.
5. Stage files by name. Never commit `build/`, `dist/`, `.build/` or screenshots.
6. Open a PR with `Closes #<n>`, what changed and the `swift test` result.
7. Maintainers merge their own PRs once `swift test` passes and review comments are handled. Only the owner releases. Don't touch `release.sh`, `Casks/` or version numbers.

## Skills

Step by step guides for the common jobs live in `.agents/skills/`. Read the one that fits before you start.

| Task | Skill |
|---|---|
| Build, run and test the app, find where code lives | [build-and-test](.agents/skills/build-and-test/SKILL.md) |
| Change the generated shell code | [shell-script](.agents/skills/shell-script/SKILL.md) |
| Add ready made shortcuts or Terminal Basics entries | [ideas-and-basics](.agents/skills/ideas-and-basics/SKILL.md) |
| Write the README, doc pages or website copy | [writing-docs](.agents/skills/writing-docs/SKILL.md) |
| Change the website in `docs/` | [website](.agents/skills/website/SKILL.md) |
| The Homebrew cask and install flow | [homebrew](.agents/skills/homebrew/SKILL.md) |
| Ship a new version (owner only) | [release](.agents/skills/release/SKILL.md) |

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
