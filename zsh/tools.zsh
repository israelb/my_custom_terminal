# Tool integrations: oh-my-zsh, nvm (lazy), rbenv, uv, ngrok.

# --- oh-my-zsh --------------------------------------------------------------
ZSH_THEME="robbyrussell"

plugins=(
  git
  zsh-autosuggestions
  zsh-syntax-highlighting
  zsh-autocomplete
  bundler
)

[[ -r $ZSH/oh-my-zsh.sh ]] && source "$ZSH/oh-my-zsh.sh"

# --- uv ---------------------------------------------------------------------
[[ -r $HOME/.local/bin/env ]] && . "$HOME/.local/bin/env"

# --- nvm (lazy) -------------------------------------------------------------
# Sourcing nvm.sh costs ~0.3-0.5 s. Instead:
#   1. put the default node version's bin dir on PATH directly, so `node`,
#      `npm`, `npx` and global npm binaries work with no shell function, and
#   2. define an `nvm` stub that loads the real nvm on first use.
_nvm_default_node_bin() {
  local dir="$NVM_DIR/versions/node" alias_file="$NVM_DIR/alias/default"
  local -a versions
  local want=""
  [[ -d $dir ]] || return 1
  [[ -r $alias_file ]] && want="$(<"$alias_file")"
  # A pinned default such as "20" or "v20.7.0" selects that version;
  # "node", "lts/*" or anything else falls back to the newest installed.
  if [[ $want == (v|)[0-9]* ]]; then
    versions=("$dir"/v${want#v}*(N/n))
  fi
  (( ${#versions} )) || versions=("$dir"/v*(N/n))
  (( ${#versions} )) || return 1
  print -r -- "${versions[-1]}/bin"
}

_nvm_node_bin="$(_nvm_default_node_bin)"
[[ -n $_nvm_node_bin && -d $_nvm_node_bin ]] && path=("$_nvm_node_bin" ${path:#$_nvm_node_bin})
unset _nvm_node_bin

# Layout: prefer Homebrew; fall back to the upstream installer's $NVM_DIR.
# The fallback works but prints a one-line notice in interactive shells.
_nvm_brew="${HOMEBREW_PREFIX:-/opt/homebrew}/opt/nvm"
if [[ -s $_nvm_brew/nvm.sh ]]; then
  _nvm_src="$_nvm_brew/nvm.sh"
  _nvm_comp="$_nvm_brew/etc/bash_completion.d/nvm"
elif [[ -s $NVM_DIR/nvm.sh ]]; then
  _nvm_src="$NVM_DIR/nvm.sh"
  _nvm_comp="$NVM_DIR/bash_completion"
  [[ -o interactive ]] && print -u2 -r -- 'nvm: loaded from $NVM_DIR; on macOS the Homebrew install is recommended (brew install nvm) - see README "nvm"'
fi
if [[ -n ${_nvm_src-} ]]; then
  nvm() {
    unset -f nvm
    source "$_nvm_src"
    [[ -s $_nvm_comp ]] && source "$_nvm_comp"
    unset _nvm_src _nvm_comp
    nvm "$@"
  }
fi
unset _nvm_brew

# --- rbenv ------------------------------------------------------------------
# `--no-rehash` skips the shim rebuild (~0.1 s) on the startup path; the rehash
# still runs, in a detached background job, so shims stay fresh.
# Kept eager (not lazy) on purpose: with this, total startup is far below budget,
# and an eager `rbenv` keeps `ruby`, `bundle`, `rspec` and `be` behaving exactly as before.
if command -v rbenv >/dev/null 2>&1; then
  eval "$(rbenv init - --no-rehash zsh)"
  (rbenv rehash >/dev/null 2>&1 &)
fi

# --- ngrok ------------------------------------------------------------------
if command -v ngrok >/dev/null 2>&1; then
  eval "$(ngrok completion)"
fi
