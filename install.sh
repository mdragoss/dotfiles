#!/usr/bin/env bash
# install.sh - bootstrap zsh config via ZDOTDIR
# Usage: curl -fsSL https://raw.githubusercontent.com/mdragoss/dotfiles/main/install.sh | bash
set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/mdragoss/dotfiles/main"
REPO_GIT="https://github.com/mdragoss/dotfiles.git"
DOTFILES_DIR="${DOTFILES_DIR:-$(mktemp -d /tmp/dotfiles-install.XXXXXX)}"
ZDOTDIR_TARGET="$HOME/.config/zsh"

log() { printf '\033[1;34m==>\033[0m %s\n' "$1"; }

# 1. Fetch the repo - git if available, plain curl fallback for minimal sandboxes
if command -v git >/dev/null 2>&1; then
  if [ -d "$DOTFILES_DIR/.git" ]; then
    log "Updating existing dotfiles checkout"
    git -C "$DOTFILES_DIR" pull --ff-only
  else
    log "Cloning dotfiles repo"
    git clone --depth 1 "$REPO_GIT" "$DOTFILES_DIR"
  fi
else
  log "git not found - downloading files individually"
  mkdir -p "$DOTFILES_DIR/zsh"
  for relative_path in zsh/.zshenv zsh/.zshrc zsh/aliases.zsh zsh/exports.zsh; do
    curl -fsSL "$REPO_RAW/$relative_path" -o "$DOTFILES_DIR/$relative_path"
  done
fi

# 2. Ensure target dirs exist
mkdir -p "$ZDOTDIR_TARGET"
XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
HISTFILE_TARGET_DIR="$XDG_STATE_HOME/zsh"
mkdir -p "$HISTFILE_TARGET_DIR"

# 2b. Sweep legacy zsh CONFIG files sitting directly in $HOME into ZDOTDIR.
#     Nothing is deleted - real files are moved with a timestamp suffix;
#     symlinks (from a prior run) are left alone since they're already right.
#     .zshrc is always replaced with the repo's version (oh-my-zsh style) -
#     your old one is preserved as a timestamped backup, not lost, just no
#     longer active.
for config_filename in .zshenv .zshrc .zprofile .zlogin .zlogout; do
  home_file="$HOME/$config_filename"
  if [ -e "$home_file" ] && [ ! -L "$home_file" ]; then
    backup_path="$ZDOTDIR_TARGET/$config_filename.moved-from-home.$(date +%s)"
    log "Moving ~/$config_filename to $backup_path"
    mv "$home_file" "$backup_path"
  fi
done

# 2c. Migrate history separately, since it now lives under XDG_STATE_HOME,
#     not ZDOTDIR. KEEP_HISTORY=1 (default) preserves existing entries by
#     appending them into the new location; KEEP_HISTORY=0 starts fresh.
KEEP_HISTORY="${KEEP_HISTORY:-1}"
NEW_HISTFILE="$HISTFILE_TARGET_DIR/history"
for legacy_history_file in "$HOME/.zsh_history" "$ZDOTDIR_TARGET/.zsh_history"; do
  if [ -e "$legacy_history_file" ] && [ ! -L "$legacy_history_file" ]; then
    if [ "$KEEP_HISTORY" = "1" ]; then
      log "KEEP_HISTORY=1 - merging $legacy_history_file into $NEW_HISTFILE"
      cat "$legacy_history_file" >> "$NEW_HISTFILE"
      rm -f "$legacy_history_file"
    else
      backup_path="$ZDOTDIR_TARGET/$(basename "$legacy_history_file").discarded.$(date +%s)"
      log "KEEP_HISTORY=0 - moving $legacy_history_file to $backup_path (not merged)"
      mv "$legacy_history_file" "$backup_path"
    fi
  fi
done

# 3. Copy configs in (not symlink - DOTFILES_DIR gets deleted at the end,
#    so nothing may depend on it continuing to exist)
backup_and_copy() {
  source_path="$1"; dest_path="$2"
  if [ -e "$dest_path" ] && [ ! -L "$dest_path" ]; then
    mv "$dest_path" "$dest_path.bak.$(date +%s)"
    log "Backed up existing $(basename "$dest_path")"
  fi
  rm -f "$dest_path"   # remove a stale symlink from an older version of this script, if any
  cp "$source_path" "$dest_path"
}

backup_and_copy "$DOTFILES_DIR/zsh/.zshenv"     "$ZDOTDIR_TARGET/.zshenv"
backup_and_copy "$DOTFILES_DIR/zsh/.zshrc"      "$ZDOTDIR_TARGET/.zshrc"
backup_and_copy "$DOTFILES_DIR/zsh/aliases.zsh" "$ZDOTDIR_TARGET/aliases.zsh"
backup_and_copy "$DOTFILES_DIR/zsh/exports.zsh" "$ZDOTDIR_TARGET/exports.zsh"

# 4. Point zsh at ZDOTDIR, resolved dynamically off ZSH_CONFIG_HOME rather
#    than a baked-in path - this makes the block safe to place in the GLOBAL
#    file too, since $HOME resolves per-user at shell-startup time.
#    Per-user (default): ~/.zshenv - zsh always reads this regardless of ZDOTDIR.
#    Global (GLOBAL=1):  the system-wide zshenv, applies to every user/script.
#      - Debian/Ubuntu-family zsh builds: /etc/zsh/zshenv
#      - macOS + Arch/Fedora/vanilla builds: /etc/zshenv
ZDOTDIR_BLOCK='[[ -z "$ZSH_CONFIG_HOME" ]] && export ZSH_CONFIG_HOME="$HOME/.config"

if [[ -d "$ZSH_CONFIG_HOME/zsh" ]]; then
  export ZDOTDIR="$ZSH_CONFIG_HOME/zsh"
fi'

write_zdotdir_export() {
  target_file="$1"
  if ! grep -q 'ZDOTDIR' "$target_file" 2>/dev/null; then
    log "Wiring ZDOTDIR resolution into $target_file"
    printf '\n%s\n' "$ZDOTDIR_BLOCK" >> "$target_file"
  else
    log "$target_file already sets ZDOTDIR - leaving it as is"
  fi
}

if [ "${GLOBAL:-0}" = "1" ]; then
  if [ -d /etc/zsh ]; then
    ETC_ZSHENV="/etc/zsh/zshenv"
  else
    ETC_ZSHENV="/etc/zshenv"
  fi

  # (any leftover ~/.zshenv was already swept into ZDOTDIR in step 2b)

  # Step 1: check whether ZDOTDIR is already wired up.
  # grep on a missing file just fails silently, so this doubles as the
  # existence check - no file and an empty file both read as "not set".
  zdotdir_already_set=false
  if grep -q 'ZDOTDIR' "$ETC_ZSHENV" 2>/dev/null; then
    zdotdir_already_set=true
    log "ZDOTDIR already set in $ETC_ZSHENV - nothing to do"
  else
    log "ZDOTDIR not set in $ETC_ZSHENV yet"
  fi

  # Step 2: only touch/write if it wasn't already set.
  if [ "$zdotdir_already_set" = false ]; then
    log "Ensuring $ETC_ZSHENV exists"
    if [ "$(id -u)" -eq 0 ]; then
      touch "$ETC_ZSHENV"
    else
      sudo touch "$ETC_ZSHENV"
    fi

    log "Writing ZDOTDIR resolution block into $ETC_ZSHENV"
    if [ "$(id -u)" -eq 0 ]; then
      printf '\n%s\n' "$ZDOTDIR_BLOCK" >> "$ETC_ZSHENV"
    else
      printf '\n%s\n' "$ZDOTDIR_BLOCK" | sudo tee -a "$ETC_ZSHENV" >/dev/null
    fi

    log "Done writing $ETC_ZSHENV - verify with: cat $ETC_ZSHENV"
  fi
else
  write_zdotdir_export "$HOME/.zshenv"
fi

log "Cleaning up - removing $DOTFILES_DIR"
rm -rf "$DOTFILES_DIR"

log "Done. Running 'exec zsh'..."
if [ -e /dev/tty ]; then
  # When this script runs via `curl | bash`, stdin is the pipe from curl,
  # not the terminal - reconnect it to the real tty so the new zsh session
  # is actually interactive instead of exiting immediately.
  exec zsh < /dev/tty
else
  # No tty available (e.g. CI, non-interactive script) - nothing to exec into.
  log "No interactive terminal detected - skipping automatic zsh launch. Run 'exec zsh' manually."
fi
