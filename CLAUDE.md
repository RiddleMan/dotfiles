# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A [chezmoi](https://www.chezmoi.io) source directory (`~/.local/share/chezmoi`) holding macOS-focused dotfiles. Files here are *sources*; they are rendered into `$HOME` by chezmoi. Edit here, never in `$HOME`.

## Commands

- `chezmoi diff` — preview what would change in `$HOME`
- `chezmoi apply` — render and apply everything; `chezmoi apply --source-path <file>` applies a single source file
- `chezmoi execute-template < file.tmpl` — render a template to check it
- `pre-commit run --all-files` — run all linters (shellcheck, shfmt, yamllint `--strict`, stylua, gitleaks, editorconfig-checker, pretty-format-json, check-added-large-files). The `commitizen` hook enforces conventional commit messages.
- `~/.config/chezmoi/chezmoi.toml` is machine-local and not in this repo; it sets `hosttype` (`private` | `work`), `email`, and GPG encryption. See `README.md`.

## Architecture

**chezmoi naming conventions drive everything.** `dot_` → leading `.`, `private_` → restricted permissions, `encrypted_*.asc` → GPG-encrypted (e.g. `private_dot_ssh/encrypted_hosts.secret.asc`), `*.tmpl` → Go templates using `.chezmoi.os`, `hosttype`, `email`, and `.chezmoidata` values.

**Data-driven package install.** `.chezmoidata/packages.yaml` (taps, brews, casks, mas apps) is rendered by `run_darwin-01-brew-install.sh.tmpl` into a `brew bundle`. To add a tool, edit the YAML, not the script. `.chezmoidata/rustup.yaml` feeds `run_rustup.sh.tmpl`.

**Run scripts** (top-level `run_*.sh.tmpl`) execute during `chezmoi apply`:
- `run_onchange_*` re-run when their rendered content changes
- `run_after_onchange_darwin-configure-*` set app preferences via `defaults write` (Dash, Rectangle, Maccy, Lungo). Dash's sync folder points at `.dash/` in this repo, which is why `.dash/Dash.dashsync/Preferences.plist` shows up as modified.
- All darwin scripts are wrapped in `{{ if eq .chezmoi.os "darwin" -}}`.

**Bootstrap.** `.install-required-tools.sh` runs as a chezmoi `read-source-state.pre` hook (configured in the user's `chezmoi.toml`) to install Xcode CLT, Homebrew, 1Password CLI and gnupg before templates are read.

**External assets.** `.chezmoiexternal.toml` pulls oh-my-zsh and zsh plugins as archives (refreshed weekly); `.chezmoiignore` excludes `.oh-my-zsh/cache/**`.

**Config areas:** `dot_config/` (incl. Neovim, lazy.nvim, `lazy-lock.json`), `dot_claude/`, `dot_hammerspoon/`, `dot_zshrc` + `zsh/` (sourced shell fragments, some templated for private servers/passwords), `dot_gitconfig.tmpl`, `private_dot_gnupg/`, `private_dot_ssh/`.

**Neovim.** Config is in `dot_config/nvim/` (`init.lua`, `lua/{options,keymaps,plugins,treeutils,chezmoi}.lua`, `lua/plugins/`). `lua/chezmoi.lua` auto-runs `chezmoi apply --source-path` on save for any file under the chezmoi source dir, so editing from Neovim applies changes immediately. Extra notes in `docs/neovim.md` and `docs/music.md`.

## Conventions

- `.editorconfig`: 2-space indent, LF, final newline, trimmed trailing whitespace.
- Use conventional commits (enforced by commitizen). Don't add a `Co-Authored-By: Claude` trailer (user preference).
- `dot_config/nvim/lazy-lock.json` and `.dash/` are excluded from JSON/editorconfig linting; don't hand-format them.

## Agent skills

### Issue tracker

Issues live in GitHub Issues for `RiddleMan/dotfiles` (via the `gh` CLI). See `docs/agents/issue-tracker.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.
