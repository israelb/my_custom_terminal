#!/usr/bin/env bash
# Install the zsh dotfiles by symlinking them into $HOME.
#
#   ./install.sh                 link zshenv/zprofile/zshrc, ~/.config/kitty, ~/.config/gitui, ~/.config/nvim and bin/* into ~/.local/bin, add the git include
#   ./install.sh --dry-run       print what would happen, change nothing
#   ./install.sh --with-tools    also brew install fzf zoxide eza powerlevel10k gitui git-delta neovim fd ripgrep tree-sitter-cli,
#                                the kitty cask and MesloLGS NF fonts, then sync the Neovim plugins headless
#   ./install.sh --uninstall     remove the links/include and restore the newest backups
#
# Idempotent: re-running changes nothing once everything is linked.
# Existing non-matching targets are moved to ~/.dotfiles-backup-<timestamp>/.
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
BACKUP_GLOB_PREFIX="$HOME/.dotfiles-backup-"

# source file (in zsh/) : target name (in $HOME)
LINKS=("zshenv:.zshenv" "zprofile:.zprofile" "zshrc:.zshrc")
# repo bin/ scripts linked into ~/.local/bin (Kitty launches them by bare name)
BIN_SCRIPTS=(kitty-run claude-sessions)
# fd/ripgrep: LazyVim file and text search; tree-sitter-cli: compiles Treesitter parsers
# (nvim-treesitter main branch requires it, https://github.com/nvim-treesitter/nvim-treesitter).
BREW_FORMULAE=(fzf zoxide eza powerlevel10k gitui git-delta neovim fd ripgrep tree-sitter-cli)
BREW_CASKS=(kitty)
GITCONFIG_INCLUDE="$DOTFILES_DIR/git/gitconfig"
# Fonts recommended by the Powerlevel10k README ("Manual font installation"),
# downloaded into ~/Library/Fonts only when missing.
FONT_BASE_URL="https://github.com/romkatv/powerlevel10k-media/raw/master"
FONT_FILES=("MesloLGS NF Regular.ttf" "MesloLGS NF Bold.ttf" "MesloLGS NF Italic.ttf" "MesloLGS NF Bold Italic.ttf")

DRY_RUN=0
WITH_TOOLS=0
UNINSTALL=0
BACKUP_DIR=""

usage() {
  sed -n '2,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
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

# Link a repo directory (not under zsh/) into $HOME, e.g. kitty -> ~/.config/kitty.
link_dir() {
  local src="$DOTFILES_DIR/$1" dst="$HOME/$2"

  if [[ -L $dst && "$(readlink "$dst")" == "$src" ]]; then
    log "ok: $dst already linked"
    return
  fi
  if [[ -e $dst || -L $dst ]]; then
    ensure_backup_dir
    act "back up $dst -> $BACKUP_DIR/$2"
    if ! ((DRY_RUN)); then
      mkdir -p "$(dirname "$BACKUP_DIR/$2")"
      mv "$dst" "$BACKUP_DIR/$2"
    fi
  fi
  act "link $dst -> $src"
  if ! ((DRY_RUN)); then
    mkdir -p "$(dirname "$dst")"
    ln -s "$src" "$dst"
  fi
}

# ~/.gitconfig holds the user's identity, so it is never replaced: add one
# include.path entry pointing at git/gitconfig instead (idempotent).
add_git_include() {
  if git config --global --get-all include.path 2>/dev/null | grep -Fxq -- "$GITCONFIG_INCLUDE"; then
    log "ok: ~/.gitconfig already includes $GITCONFIG_INCLUDE"
    return
  fi
  act "git config --global --add include.path $GITCONFIG_INCLUDE"
  ((DRY_RUN)) || git config --global --add include.path "$GITCONFIG_INCLUDE"
}

remove_git_include() {
  if git config --global --get-all include.path 2>/dev/null | grep -Fxq -- "$GITCONFIG_INCLUDE"; then
    act "git config --global --unset include.path $GITCONFIG_INCLUDE"
    ((DRY_RUN)) || git config --global --fixed-value --unset include.path "$GITCONFIG_INCLUDE"
  else
    log "ok: no gitconfig include to remove"
  fi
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
      log "ok: cask $pkg already installed"
    else
      act "brew install --cask $pkg"
      ((DRY_RUN)) || brew install --cask "$pkg"
    fi
  done
  install_fonts
  sync_nvim_plugins
}

# Install LazyVim and its plugins now so the first interactive `nvim` is instant.
# `Lazy! sync` waits until done (bang), per https://lazy.folke.io/usage.
sync_nvim_plugins() {
  if ((DRY_RUN)); then
    act 'nvim --headless "+Lazy! sync" +qa'
    return
  fi
  if ! command -v nvim >/dev/null 2>&1; then
    log "note: nvim not on PATH; skipping the plugin sync"
  elif [[ ! -L $HOME/.config/nvim || "$(readlink "$HOME/.config/nvim")" != "$DOTFILES_DIR/nvim" ]]; then
    log "note: ~/.config/nvim is not linked to this repo; skipping the plugin sync"
  else
    log "nvim --headless \"+Lazy! sync\" +qa"
    nvim --headless "+Lazy! sync" +qa || log "warning: the plugin sync failed; run :Lazy sync inside nvim" >&2
  fi
}

install_fonts() {
  local font dir="$HOME/Library/Fonts" url tmp_file
  for font in "${FONT_FILES[@]}"; do
    if [[ -e $dir/$font ]]; then
      log "ok: font $font already installed"
      continue
    fi
    url="$FONT_BASE_URL/${font// /%20}"
    act "download $url -> $dir/$font"
    if ! ((DRY_RUN)); then
      mkdir -p "$dir"
      tmp_file="$(mktemp "$dir/.font-download.XXXXXX")"
      if curl -fsSL -o "$tmp_file" "$url"; then
        mv "$tmp_file" "$dir/$font"
      else
        rm -f "$tmp_file"
        log "error: could not download $font" >&2
        return 1
      fi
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

uninstall_dir() {
  local src="$DOTFILES_DIR/$1" dst="$HOME/$2" backup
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
    uninstall_dir kitty .config/kitty
    uninstall_dir gitui .config/gitui
    uninstall_dir nvim .config/nvim
    for pair in "${BIN_SCRIPTS[@]}"; do uninstall_dir "bin/$pair" ".local/bin/$pair"; done
    remove_git_include
    exit 0
  fi

  if [[ ! -d $HOME/.oh-my-zsh ]]; then
    log "note: ~/.oh-my-zsh not found; install oh-my-zsh and the custom plugins (see README)"
  fi

  for pair in "${LINKS[@]}"; do link_one "${pair%%:*}" "${pair##*:}"; done
  link_dir kitty .config/kitty
  link_dir gitui .config/gitui
  link_dir nvim .config/nvim
  for pair in "${BIN_SCRIPTS[@]}"; do link_dir "bin/$pair" ".local/bin/$pair"; done
  add_git_include
  create_local
  ((WITH_TOOLS)) && install_tools

  if ((DRY_RUN)); then log "dry run complete: nothing was changed"; else log "done: open a new terminal or run: exec zsh"; fi
}

main "$@"
