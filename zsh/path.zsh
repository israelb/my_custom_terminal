# PATH construction. `typeset -U` keeps entries unique; every helper skips
# directories that do not exist, so the same file works on any machine.

typeset -U path PATH

# path_prepend_if_dir <dir...>: add to the front when the dir exists.
# Dirs are added in argument order, so the LAST argument ends up first.
path_prepend_if_dir() {
  local d
  for d in "$@"; do
    [[ -d $d ]] && path=("$d" ${path:#$d})
  done
}

# path_append_if_dir <dir...>: add to the end when the dir exists.
path_append_if_dir() {
  local d
  for d in "$@"; do
    [[ -d $d ]] && path=(${path:#$d} "$d")
  done
}

_brew_prefix="${HOMEBREW_PREFIX:-/opt/homebrew}"

# Lowest priority first (each call pushes to the front).
path_prepend_if_dir \
  "$_brew_prefix/opt/libpq/bin" \
  "$HOME/bin" \
  "$HOME/.local/bin" \
  /usr/local/bin \
  "$_brew_prefix/opt/postgresql@17/bin"

# LM Studio CLI (lms).
path_append_if_dir "$HOME/.lmstudio/bin"

# kitty and kitten from the app bundle (the official installer and the Homebrew
# cask both place kitty.app in /Applications). Kitty advises symlinking, not
# copying; a PATH entry does the same without touching ~/.local/bin.
# https://sw.kovidgoyal.net/kitty/binary/
path_append_if_dir /Applications/kitty.app/Contents/MacOS

unset _brew_prefix
