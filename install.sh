#!/usr/bin/env bash
# Install the zsh dotfiles by symlinking them into $HOME.
#
#   ./install.sh                 link zshenv/zprofile/zshrc, create zsh/local.zsh
#   ./install.sh --dry-run       print what would happen, change nothing
#   ./install.sh --with-tools    also brew install starship fzf zoxide eza + Nerd Font
#   ./install.sh --uninstall     remove the links and restore the newest backups
#
# Idempotent: re-running changes nothing once everything is linked.
# Existing non-matching targets are moved to ~/.dotfiles-backup-<timestamp>/.
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
BACKUP_GLOB_PREFIX="$HOME/.dotfiles-backup-"

# source file (in zsh/) : target name (in $HOME)
LINKS=("zshenv:.zshenv" "zprofile:.zprofile" "zshrc:.zshrc")
BREW_FORMULAE=(starship fzf zoxide eza)
BREW_CASKS=(font-jetbrains-mono-nerd-font)

DRY_RUN=0
WITH_TOOLS=0
UNINSTALL=0
BACKUP_DIR=""

usage() {
  sed -n '2,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

log() { printf '%s\n' "$*"; }
act() { if ((DRY_RUN)); then log "would: $*"; else log "$*"; fi; }

ensure_backup_dir() {
  if [[ -z $BACKUP_DIR ]]; then
    BACKUP_DIR="${BACKUP_GLOB_PREFIX}$(date +%Y%m%d-%H%M%S)"
    ((DRY_RUN)) || mkdir -p "$BACKUP_DIR"
  fi
}

link_one() {
  local src="$DOTFILES_DIR/zsh/$1" dst="$HOME/$2"

  if [[ -L $dst && "$(readlink "$dst")" == "$src" ]]; then
    log "ok: $dst already linked"
    return
  fi

  if [[ -e $dst || -L $dst ]]; then
    ensure_backup_dir
    act "back up $dst -> $BACKUP_DIR/$2"
    ((DRY_RUN)) || mv "$dst" "$BACKUP_DIR/$2"
  fi

  act "link $dst -> $src"
  ((DRY_RUN)) || ln -s "$src" "$dst"
}

create_local() {
  local local_file="$DOTFILES_DIR/zsh/local.zsh"
  if [[ -e $local_file ]]; then
    log "ok: zsh/local.zsh exists (left untouched)"
  else
    act "create zsh/local.zsh from zsh/local.zsh.example"
    ((DRY_RUN)) || cp "$DOTFILES_DIR/zsh/local.zsh.example" "$local_file"
  fi
}

install_tools() {
  local pkg
  if ! command -v brew >/dev/null 2>&1; then
    if ((DRY_RUN)); then
      log "note: Homebrew not found; a real run would stop here"
    else
      log "error: Homebrew not found; install it from https://brew.sh first" >&2
      return 1
    fi
  fi
  for pkg in "${BREW_FORMULAE[@]}"; do
    if ! ((DRY_RUN)) && brew list --formula "$pkg" >/dev/null 2>&1; then
      log "ok: $pkg already installed"
    else
      act "brew install $pkg"
      ((DRY_RUN)) || brew install "$pkg"
    fi
  done
  for pkg in "${BREW_CASKS[@]}"; do
    if ! ((DRY_RUN)) && brew list --cask "$pkg" >/dev/null 2>&1; then
      log "ok: $pkg already installed"
    else
      act "brew install --cask $pkg"
      ((DRY_RUN)) || brew install --cask "$pkg"
    fi
  done
}

# Newest backup directory that contains the given file name, or nothing.
find_backup_for() {
  local name="$1" dir found=""
  for dir in "${BACKUP_GLOB_PREFIX}"*/; do
    [[ -e ${dir}${name} || -L ${dir}${name} ]] && found="${dir%/}"
  done
  printf '%s' "$found"
}

uninstall_one() {
  local src="$DOTFILES_DIR/zsh/$1" dst="$HOME/$2" backup

  if [[ -L $dst && "$(readlink "$dst")" == "$src" ]]; then
    act "remove link $dst"
    ((DRY_RUN)) || rm "$dst"
  elif [[ -e $dst || -L $dst ]]; then
    log "skip: $dst is not managed by this repo"
    return
  fi

  backup="$(find_backup_for "$2")"
  if [[ -n $backup && ! -e $dst && ! -L $dst ]]; then
    act "restore $backup/$2 -> $dst"
    ((DRY_RUN)) || mv "$backup/$2" "$dst"
  else
    log "ok: no backup to restore for $2"
  fi
}

main() {
  local arg pair
  for arg in "$@"; do
    case "$arg" in
      --dry-run) DRY_RUN=1 ;;
      --with-tools) WITH_TOOLS=1 ;;
      --uninstall) UNINSTALL=1 ;;
      -h | --help) usage; exit 0 ;;
      *) log "error: unknown option: $arg" >&2; usage >&2; exit 2 ;;
    esac
  done

  if ((UNINSTALL)); then
    for pair in "${LINKS[@]}"; do uninstall_one "${pair%%:*}" "${pair##*:}"; done
    exit 0
  fi

  if [[ ! -d $HOME/.oh-my-zsh ]]; then
    log "note: ~/.oh-my-zsh not found; install oh-my-zsh and the custom plugins (see README)"
  fi

  for pair in "${LINKS[@]}"; do link_one "${pair%%:*}" "${pair##*:}"; done
  create_local
  ((WITH_TOOLS)) && install_tools

  if ((DRY_RUN)); then log "dry run complete: nothing was changed"; else log "done: open a new terminal or run: exec zsh"; fi
}

main "$@"
