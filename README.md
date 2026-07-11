# dotfiles

Personal zsh configuration, installed via a single script. Nothing lingers in
`$HOME` after install - no `~/.dotfiles`, no leftover `~/.zshrc`, no clone
directory. Everything lives under `~/.config/zsh`.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/mdragoss/dotfiles/main/install.sh | bash
```

For a fully clean `$HOME` - points zsh at `ZDOTDIR` via a system-wide
`/etc/zshenv` instead of a per-user `~/.zshenv` stub (needs `sudo`):

```bash
curl -fsSL https://raw.githubusercontent.com/mdragoss/dotfiles/main/install.sh | GLOBAL=1 bash
```

The script ends by `exec`-ing into a fresh `zsh` session, so you land
directly in the new config - no need to open a new terminal.

## Structure

```
dotfiles/
├── install.sh
└── zsh/
    ├── .zshenv       → ~/.config/zsh/.zshenv
    ├── .zshrc        → ~/.config/zsh/.zshrc
    ├── aliases.zsh   → ~/.config/zsh/aliases.zsh
    └── exports.zsh   → ~/.config/zsh/exports.zsh
```

Files are **copied** into place, not symlinked - the repo is cloned into a
throwaway `/tmp` directory during install and deleted once copying is done,
so nothing on disk depends on the repo continuing to exist.

## What the installer does

1. Clones (or curl-downloads, if `git` isn't available) the repo into a
   temp directory.
2. Sweeps any legacy `.zshenv` / `.zshrc` / `.zprofile` / `.zlogin` /
   `.zlogout` sitting directly in `$HOME` into `~/.config/zsh`, timestamped
   as backups - nothing is deleted. `.zshrc` is always replaced with this
   repo's version (oh-my-zsh style).
3. Migrates existing zsh history into `$XDG_STATE_HOME/zsh/history`
   (history is *state*, not config, so it doesn't live under `ZDOTDIR`).
4. Copies the four config files into `~/.config/zsh`.
5. Points zsh at `ZDOTDIR`:
   - **Per-user (default)**: writes a small resolver block into
     `~/.zshenv` - the one file zsh always reads regardless of `ZDOTDIR`.
   - **`GLOBAL=1`**: writes the same block into the system-wide `zshenv`
     (`/etc/zshenv`, or `/etc/zsh/zshenv` on Debian/Ubuntu) instead, so
     `~/.zshenv` never needs to exist at all.
6. Deletes the temp clone directory.
7. `exec zsh`, reconnected to your real terminal even when run through a
   pipe.

## Flags (environment variables)

| Variable | Default | Effect |
|---|---|---|
| `GLOBAL` | `0` | `1` writes `ZDOTDIR` resolution to the system `zshenv` instead of `~/.zshenv` |
| `KEEP_HISTORY` | `1` | `0` discards found history instead of merging it into the new location (backed up, not deleted) |
| `DOTFILES_DIR` | random `/tmp` dir | override the working clone location |

Example:

```bash
GLOBAL=1 KEEP_HISTORY=0 curl -fsSL https://raw.githubusercontent.com/mdragoss/dotfiles/main/install.sh | bash
```

## Aliases

**Git** - `gs`, `gd`, `gds`, `ga`, `gaa`, `gc`, `gcm`, `gco`, `gb`, `gp`,
`gpl`, `gl`, `gst`, `gstp`

**Docker** - `d`, `dc`, `dps`, `dpsa`, `dimg`, `dex`, `dlogs`, `dstop`,
`dprune`

**Python / uv / ruff** - `py`, `mkvenv`, `av`, `newvenv` (create `.venv`,
activate, install `uv`), `uvr`, `uvs`, `uva`, `uvrm`, `lint`, `lintfix`,
`fmt`

## Requirements

- zsh
- `curl`
- `git` (optional - falls back to per-file `curl` downloads if missing)

## Notes

- Because files are copied rather than symlinked, editing
  `~/.config/zsh/.zshrc` directly won't change this repo - re-run the
  installer (or a future `update.sh`) to pull in repo changes.
- Safe to re-run: existing configs are backed up with a timestamp suffix,
  never overwritten silently.
