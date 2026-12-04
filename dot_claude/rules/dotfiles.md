# Dotfiles

`$HOME` config on this machine is managed by chezmoi. The source repo is at `chezmoi source-path` (normally `~/.local/share/chezmoi`); its `CLAUDE.md` describes the layout.

- Edit the source, never the rendered file in `$HOME`: the next `chezmoi apply` overwrites it. `chezmoi source-path <file>` maps a `$HOME` file to its source and errors if the file isn't managed.
- Apply a single edited source with `chezmoi apply --source-path <source>`.

## Installing tools

Covers machine-wide installs: `brew`, `mas`, `rustup`, `cargo install`/`binstall`, `volta`, `npm`/`pnpm -g`, `pipx`, `uv tool`, `go install`, `gem`, `claude plugin install`, `skills add`. Project dependencies (`npm i`, `cargo add`, `uv add`, …) and no-install runners (`pnpm dlx`, `npx`, `uvx`) are exempt.

1. Package already in a dotfiles list: install it without asking.
2. Otherwise ask with AskUserQuestion, also when the user asked for the install, unless they already said which:
    - **One-off**: just install it.
    - **Add to dotfiles**: see step 3.
    - **Add to dotfiles, this hosttype only**: only where the list has a hosttype split (`cask_by_hosttype`, or `claude.work` on a work machine). `chezmoi execute-template '{{ .hosttype }}'` prints the hosttype.
3. For dotfiles: install directly, add the package to its list, then commit only the files you changed in the source repo with a conventional message (e.g. `feat(brew): add ripgrep`). Don't push, and don't run `chezmoi apply`: it reruns every run script, including `brew bundle`.

Lists, under `.chezmoidata/`:

- `packages.yaml`: `packages.darwin.{tap,brew,cask,mas}`, `cask_by_hosttype.{private,work}`
- `rustup.yaml`: `rustup.{target,component,toolchain}`; cargo tools go in `binstall`
- `claude.yaml`: `claude.common.{skills,marketplaces,plugins}`; `claude.work.*` for work-only

No list for the installer (global npm, pipx, `uv tool`, `go install`, `gem`, `volta` beyond node): use the brew formula if one exists, otherwise ask before adding a new data file and run script.
