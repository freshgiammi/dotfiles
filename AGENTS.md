# Dotfiles

This is the chezmoi source for two machines, a Mac (Apple Silicon) and an Arch laptop. `.chezmoiroot` points chezmoi at `home/`, so everything at the repo root (this file, `scripts/`, `.github/`, `install.sh`) stays in the repo and never reaches a home folder. `root/` holds the Arch system files under `/etc`, applied as root by `rootmoi` (`home/dot_local/bin/executable_rootmoi.tmpl`, a chezmoi wrapper with its own config), which `run_after_20-run-rootmoi` calls on Linux. `home/dot_agents/AGENTS.md` is a different file: the user's global agent instructions, deployed to every machine.

## How files reach a machine

chezmoi copies files; only `symlink_` entries become links. Apps rewrite their own config, so the live file drifts from the repo: `chezmoi status` shows the drift, `chezmoi re-add <path>` brings an edit back, and `chezmoi add <path>` brings in a new file. Templates (`.tmpl`) are edited in the repo by hand, since `re-add` skips them.

The source name carries the target's mode: `private_` gives 600 or 700, `executable_` gives 755. A script or private folder without its prefix loses its mode on apply, so check a new file with `chezmoi apply --dry-run -v` and read any `old mode`/`new mode` pair.

OS gating lives in two places: `home/.chezmoiignore` keeps Linux-only paths off macOS and `Library` off Linux, and Linux scripts wrap their body in `{{ if eq .chezmoi.os "linux" }}`. Packages come from `home/.chezmoidata/packages.yaml` through the `run_onchange_before_*-install-packages` scripts, which run before any file is written and again whenever the list changes. oh-my-zsh and its plugins are archives from `home/.chezmoiexternal.toml`.

## Working on a live machine

The user's home folder is live state. Investigate with read-only commands (`chezmoi diff`, `chezmoi status`, `chezmoi apply --dry-run -v`), show the user what an apply would change, and leave `chezmoi apply` to the user. Before an apply, every live line the repo lacks is either brought into the repo or confirmed by the user as dropped.

## Public repo

The repo is public, so a change carries only what anyone may read: no secrets, no work details (employer, orgs, internal repos, channels, people), no personal email. Identity comes from the prompts in `home/.chezmoi.yaml.tmpl`. Secrets live in `~/.secrets.zsh`, which `.zshrc` sources, and Claude Code's auto-mode rules and hooks in `~/.config/claude/auto-mode.json` and `~/.config/claude/hooks.json`, which `settings.json.tmpl` reads when they exist; all stay outside the repo. Grep a change for private names before committing.

## Agent skills

`home/dot_agents/skills` tracks the user's own skills. Skills that skills.sh installs are recorded in `home/dot_agents/dot_skill-lock.json` instead, and `scripts/check-skills-lock.sh` enforces the split in the pre-commit hook and in CI. `home/.chezmoiscripts/run_after_50-link-claude-skills.sh.tmpl` links every skill folder in `~/.agents/skills` into `~/.claude/skills` on apply and leaves real directories there alone, so Claude needs no copied skill folder.

## Git

Commit subjects follow `scope: lowercase summary`, with the area as scope (`zsh`, `packages`, `gitconfig`, `kde`, `skills`). `master` is protected: changes land through a PR once the `check` job passes. Commit and tag signing is off on every machine by choice.
