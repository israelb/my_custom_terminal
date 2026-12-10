#!/usr/bin/env bash
# Install the zsh dotfiles by symlinking them into $HOME.
#
#   ./install.sh                 menu on a terminal; otherwise link zshenv/zprofile/zshrc, ~/.config/kitty, ~/.config/gitui, ~/.config/nvim and bin/* into ~/.local/bin, add the git include,
#                                and link the Claude Code theme(s) into ~/.claude/themes
#   ./install.sh --dry-run       print what would happen, change nothing
#   ./install.sh --with-tools    also brew install fzf zoxide eza bat powerlevel10k gitui git-delta neovim fd ripgrep tree-sitter-cli,
#                                the kitty cask and MesloLGS NF fonts, then sync the Neovim plugins headless; with the
#                                claude component, also install the reviewed Claude Code plugins (CLAUDE_PLUGINS)
#   ./install.sh --uninstall     remove the links/include and restore the newest backups
#   ./install.sh --only zsh,nvim act only on these components, with any mode above; valid names:
#                                zsh kitty gitui nvim git bin claude (default: all of them)
#   ./install.sh --menu          choose components, mode and tools interactively; with no arguments
#                                on a terminal the menu opens by itself (never without a terminal)
#
# OS: macOS (darwin), WSL2 and plain Linux are detected; override with DOTFILES_OS=darwin|wsl|linux.
# On WSL2/Linux --with-tools uses apt (sudo), clones powerlevel10k, and only notes the tools apt lacks;
# WSL2 skips the kitty link and the fonts (install MesloLGS NF on the Windows side).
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
# Claude Code custom themes (claude/themes/*.json), linked file by file into ~/.claude/themes
# so themes from other sources stay; pick one in Claude Code with /theme.
CLAUDE_THEMES=(catppuccin-mocha.json)
# Third-party Claude Code plugins installed by --with-tools: "<plugin@marketplace> <owner/repo#commit> [key=value...]".
# Each is pinned to the commit whose source was read before adding it here; to move one, read
# the new commit's source first. filetree's work=off keeps it from moving the session to other repos.
CLAUDE_PLUGINS=(
  "filetree@claude-code-filetree data-goblin/claude-code-filetree#db2d757d6c4d4dc4c6c1140d3a7e61bf8af0ed75 work=off"
  "image-view@claude-image-view jarrodwatts/claude-image-view#370b8e7bc0708bebe9762e63534f7ca18bc3e802"
)
# bat: colored cat and man pages (zsh/aliases.zsh); fd/ripgrep: LazyVim file and text search; tree-sitter-cli: compiles Treesitter parsers
# (nvim-treesitter main branch requires it, https://github.com/nvim-treesitter/nvim-treesitter).
BREW_FORMULAE=(fzf zoxide eza bat powerlevel10k gitui git-delta neovim fd ripgrep tree-sitter-cli)
BREW_CASKS=(kitty)
GITCONFIG_INCLUDE="$DOTFILES_DIR/git/gitconfig"
# Fonts recommended by the Powerlevel10k README ("Manual font installation"),
# downloaded into ~/Library/Fonts only when missing.
FONT_BASE_URL="https://github.com/romkatv/powerlevel10k-media/raw/master"
FONT_FILES=("MesloLGS NF Regular.ttf" "MesloLGS NF Bold.ttf" "MesloLGS NF Italic.ttf" "MesloLGS NF Bold Italic.ttf")

# apt packages for --with-tools on Linux/WSL (fd-find is exposed as `fd`, see link_fd;
# bat installs as `batcat`, which zsh/aliases.zsh uses directly).
APT_PACKAGES=(zsh git curl unzip build-essential fzf zoxide bat ripgrep fd-find neovim fontconfig)
P10K_DIR="$HOME/powerlevel10k"

# darwin, wsl or linux. DOTFILES_OS overrides detection so tests never depend on the host.
detect_os() {
  case "${DOTFILES_OS:-}" in
    darwin | wsl | linux) printf '%s' "$DOTFILES_OS"; return ;;
    "") ;;
    *) printf 'error: invalid DOTFILES_OS: %s (use darwin, wsl or linux)\n' "$DOTFILES_OS" >&2; return 1 ;;
  esac
  if [[ "$(uname -s)" == Darwin ]]; then
    printf darwin
  elif [[ -n ${WSL_DISTRO_NAME:-} ]] || grep -qi microsoft /proc/version 2>/dev/null; then
    printf wsl
  else
    printf linux
  fi
}
OS="$(detect_os)" || exit 2

DRY_RUN=0
WITH_TOOLS=0
UNINSTALL=0
BACKUP_DIR=""

# Components, in install order. zsh: ~/.zshenv ~/.zprofile ~/.zshrc and zsh/local.zsh;
# kitty, gitui, nvim: their ~/.config dirs; git: the ~/.gitconfig include; bin: ~/.local/bin scripts;
# claude: Claude Code themes in ~/.claude/themes.
COMPONENTS=(zsh kitty gitui nvim git bin claude)
# Comma-separated selection; every component unless --only narrows it.
ONLY="zsh,kitty,gitui,nvim,git,bin,claude"

# selected <component>: true when the component is part of this run.
selected() { [[ ",$ONLY," == *",$1,"* ]]; }

# set_only <list>: validate a comma-separated component list and store it in ONLY.
set_only() {
  local list="$1" valid="${COMPONENTS[*]}" name known c names
  if [[ -z $list || $list == ,* || $list == *, || $list == *,,* ]]; then
    log "error: --only needs a comma-separated list of components ($valid)" >&2
    exit 2
  fi
  # read -a splits on commas without filename expansion, so `z?h` is never globbed.
  IFS=, read -r -a names <<<"$list"
  for name in "${names[@]}"; do
    known=0
    for c in "${COMPONENTS[@]}"; do [[ $name == "$c" ]] && known=1; done
    if ((!known)); then
      log "error: unknown component: $name (valid: $valid)" >&2
      exit 2
    fi
  done
  ONLY="$list"
}

# What each component links, shown next to it in the menu. The ~ is display text, not a path.
# shellcheck disable=SC2088
component_label() {
  case "$1" in
    zsh) printf '~/.zshenv ~/.zprofile ~/.zshrc, zsh/local.zsh' ;;
    kitty) if [[ $OS == wsl ]]; then printf '~/.config/kitty (skipped on WSL2)'; else printf '~/.config/kitty'; fi ;;
    gitui) printf '~/.config/gitui' ;;
    nvim) printf '~/.config/nvim' ;;
    git) printf 'include in ~/.gitconfig (delta pager)' ;;
    bin) printf '~/.local/bin/kitty-run, ~/.local/bin/claude-sessions' ;;
  esac
}

# The non-interactive command equivalent to the current selection.
equivalent_command() {
  local cmd="./install.sh"
  [[ $ONLY == "zsh,kitty,gitui,nvim,git,bin,claude" ]] || cmd="$cmd --only $ONLY"
  ((DRY_RUN)) && cmd="$cmd --dry-run"
  ((UNINSTALL)) && cmd="$cmd --uninstall"
  ((WITH_TOOLS && !UNINSTALL)) && cmd="$cmd --with-tools"
  printf '%s' "$cmd"
}

cancel() {
  log "cancelled: nothing changed"
  exit 0
}

# Interactive menu: toggle components, pick the mode and tools, confirm.
# Starts from the flags already parsed; leaves the choice in ONLY, DRY_RUN, UNINSTALL, WITH_TOOLS.
# Plain bash 3.2 (macOS system bash): reads one answer per line from stdin; end of input cancels.
run_menu() {
  local i c mark mode tools answer list
  while :; do
    log ""
    log "Components (type a number to toggle):"
    i=1
    for c in "${COMPONENTS[@]}"; do
      if selected "$c"; then mark="x"; else mark=" "; fi
      log "  $i) [$mark] $(printf '%-6s' "$c") $(component_label "$c")"
      i=$((i + 1))
    done
    if ((UNINSTALL)); then
      mode="uninstall"
    elif ((DRY_RUN)); then
      mode="preview (dry run)"
    else
      mode="install"
    fi
    if ((WITH_TOOLS)); then tools="yes"; else tools="no"; fi
    log "  m) mode: $mode"
    log "  t) with tools (packages and fonts): $tools"
    log "  c) continue    q) quit"
    printf 'Choice: '
    read -r answer || { log ""; cancel; }
    case "$answer" in
      [1-9])
        if ((answer > ${#COMPONENTS[@]})); then
          log "unknown choice: $answer"
          continue
        fi
        c="${COMPONENTS[answer - 1]}"
        list=""
        for i in "${COMPONENTS[@]}"; do
          if [[ $i == "$c" ]]; then
            selected "$i" && continue
          else
            selected "$i" || continue
          fi
          list="${list:+$list,}$i"
        done
        ONLY="$list"
        ;;
      m)
        if ((UNINSTALL)); then
          UNINSTALL=0 DRY_RUN=0
        elif ((DRY_RUN)); then
          UNINSTALL=1 DRY_RUN=0
        else
          DRY_RUN=1
        fi
        ;;
      t) WITH_TOOLS=$((!WITH_TOOLS)) ;;
      c | "")
        if [[ -z $ONLY ]]; then
          log "select at least one component"
          continue
        fi
        break
        ;;
      q) cancel ;;
      *) log "unknown choice: $answer" ;;
    esac
  done
  log ""
  log "Equivalent command: $(equivalent_command)"
  printf 'Run it? [y/N] '
  read -r answer || { log ""; cancel; }
  case "$answer" in
    y | Y | yes) ;;
    *) cancel ;;
  esac
  ((UNINSTALL)) && WITH_TOOLS=0
  return 0
}

usage() {
  # The whole comment header after the shebang, so a new line there is never cut off.
  awk 'NR == 1 { next } /^#/ { sub(/^# ?/, ""); print; next } { exit }' "${BASH_SOURCE[0]}"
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

# Claude Code plugins from CLAUDE_PLUGINS: add each pinned marketplace, then install with its
# options. One already installed is left as it is; a failure warns and the run goes on.
install_claude_plugins() {
  local entry id source rest installed="" kv
  local -a options args
  if ! ((DRY_RUN)); then
    if ! command -v claude >/dev/null 2>&1; then
      log "note: claude not on PATH; skipping the Claude Code plugins"
      return
    fi
    installed="$(claude plugin list 2>/dev/null || true)"
  fi
  for entry in "${CLAUDE_PLUGINS[@]}"; do
    read -r id source rest <<<"$entry"
    read -r -a options <<<"$rest"
    if [[ $installed == *"$id"* ]]; then
      log "ok: $id already installed"
      continue
    fi
    args=(plugin install "$id")
    # ${a[@]+...}: bash 3.2 (macOS) with set -u treats an empty array as unbound.
    for kv in ${options[@]+"${options[@]}"}; do args+=(--config "$kv"); done
    act "claude plugin marketplace add $source"
    act "claude ${args[*]}"
    ((DRY_RUN)) && continue
    if ! claude plugin marketplace add "$source" || ! claude "${args[@]}"; then
      log "warning: could not install $id; run the two commands above by hand" >&2
    fi
  done
}

install_tools() {
  local pkg
  if [[ $OS != darwin ]]; then
    install_tools_apt
    return
  fi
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

# Ubuntu/Debian (WSL2 and plain Linux): apt for what it ships, a clone for powerlevel10k,
# a note for the tools that have no reliable apt package.
install_tools_apt() {
  if ! ((DRY_RUN)) && ! command -v apt-get >/dev/null 2>&1; then
    log "error: apt-get not found; --with-tools supports Debian/Ubuntu only" >&2
    return 1
  fi
  act "sudo apt-get update"
  ((DRY_RUN)) || sudo apt-get update
  act "sudo apt-get install -y ${APT_PACKAGES[*]}"
  ((DRY_RUN)) || sudo apt-get install -y "${APT_PACKAGES[@]}"
  link_fd
  if [[ -d $P10K_DIR ]]; then
    log "ok: powerlevel10k already cloned in $P10K_DIR"
  else
    act "git clone --depth=1 https://github.com/romkatv/powerlevel10k.git $P10K_DIR"
    ((DRY_RUN)) || git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$P10K_DIR"
  fi
  log "note: eza is not installed automatically; see https://github.com/eza-community/eza/blob/main/INSTALL.md"
  log "note: gitui is not installed automatically; see https://github.com/gitui-org/gitui#installation"
  log "note: git-delta is not installed automatically; see https://dandavison.github.io/delta/installation.html"
  log "note: tree-sitter-cli is not installed automatically; install it with npm or cargo (https://github.com/tree-sitter/tree-sitter)"
  log "note: apt's neovim may be older than LazyVim needs; see https://github.com/neovim/neovim/blob/master/INSTALL.md"
  install_fonts
  sync_nvim_plugins
}

# Debian names the binary fdfind; expose it as `fd` in ~/.local/bin (idempotent).
link_fd() {
  local dst="$HOME/.local/bin/fd"
  if [[ -e $dst || -L $dst ]]; then
    log "ok: $dst already exists"
    return
  fi
  if ! ((DRY_RUN)) && ! command -v fdfind >/dev/null 2>&1; then
    log "note: fdfind not on PATH; skipping the fd link"
    return
  fi
  act "link $dst -> fdfind"
  if ! ((DRY_RUN)); then
    mkdir -p "$HOME/.local/bin"
    ln -s "$(command -v fdfind)" "$dst"
  fi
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
  if [[ $OS == wsl ]]; then
    log "note: install the MesloLGS NF fonts on the Windows side and select them in Windows Terminal; skipping fonts here"
    return
  elif [[ $OS == linux ]]; then
    dir="$HOME/.local/share/fonts"
  fi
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
  if [[ $OS == linux ]]; then
    if command -v fc-cache >/dev/null 2>&1 || ((DRY_RUN)); then
      act "fc-cache -f"
      ((DRY_RUN)) || fc-cache -f
    fi
  fi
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
  local arg pair menu=0
  # No arguments on a terminal: open the menu. Agents, CI and pipes never get a prompt.
  if (($# == 0)) && [[ -t 0 && -t 1 ]]; then menu=1; fi
  while (($#)); do
    arg="$1"
    shift
    case "$arg" in
      --dry-run) DRY_RUN=1 ;;
      --with-tools) WITH_TOOLS=1 ;;
      --uninstall) UNINSTALL=1 ;;
      --only)
        (($#)) || set_only ""
        set_only "$1"
        shift
        ;;
      --only=*) set_only "${arg#--only=}" ;;
      --menu) menu=1 ;;
      -h | --help) usage; exit 0 ;;
      *) log "error: unknown option: $arg" >&2; usage >&2; exit 2 ;;
    esac
  done
  if ((menu)); then run_menu; fi

  if ((UNINSTALL)); then
    if selected zsh; then
      for pair in "${LINKS[@]}"; do uninstall_one "${pair%%:*}" "${pair##*:}"; done
    fi
    if selected kitty && [[ $OS != wsl ]]; then uninstall_dir kitty .config/kitty; fi
    if selected gitui; then uninstall_dir gitui .config/gitui; fi
    if selected nvim; then uninstall_dir nvim .config/nvim; fi
    if selected bin; then
      for pair in "${BIN_SCRIPTS[@]}"; do uninstall_dir "bin/$pair" ".local/bin/$pair"; done
    fi
    if selected claude; then
      for pair in "${CLAUDE_THEMES[@]}"; do uninstall_dir "claude/themes/$pair" ".claude/themes/$pair"; done
    fi
    if selected git; then remove_git_include; fi
    exit 0
  fi

  if selected zsh && [[ ! -d $HOME/.oh-my-zsh ]]; then
    log "note: ~/.oh-my-zsh not found; install oh-my-zsh and the custom plugins (see README)"
  fi

  if selected zsh; then
    for pair in "${LINKS[@]}"; do link_one "${pair%%:*}" "${pair##*:}"; done
  fi
  if selected kitty; then
    if [[ $OS == wsl ]]; then
      log "note: skipping kitty config on WSL2 (Windows Terminal is the terminal there)"
    else
      link_dir kitty .config/kitty
    fi
  fi
  if selected gitui; then link_dir gitui .config/gitui; fi
  if selected nvim; then link_dir nvim .config/nvim; fi
  if selected bin; then
    for pair in "${BIN_SCRIPTS[@]}"; do link_dir "bin/$pair" ".local/bin/$pair"; done
  fi
  if selected claude; then
    for pair in "${CLAUDE_THEMES[@]}"; do link_dir "claude/themes/$pair" ".claude/themes/$pair"; done
  fi
  if selected git; then add_git_include; fi
  if selected zsh; then create_local; fi
  if ((WITH_TOOLS)) && selected claude; then install_claude_plugins; fi
  ((WITH_TOOLS)) && install_tools

  if ((DRY_RUN)); then log "dry run complete: nothing was changed"; else log "done: open a new terminal or run: exec zsh"; fi
}

main "$@"
