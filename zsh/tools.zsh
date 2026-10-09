# Tool integrations: oh-my-zsh, nvm (lazy), rbenv, uv, ngrok.

# --- oh-my-zsh --------------------------------------------------------------
# Prompt: Powerlevel10k when installed, else the plain robbyrussell theme. Lookup
# order: the Homebrew formula `powerlevel10k`, then a git clone in ~/powerlevel10k
# (Linux/WSL2), then the oh-my-zsh custom themes dir. oh-my-zsh gets an empty theme for p10k and the
# theme is sourced after oh-my-zsh, as the p10k README prescribes.
_p10k_theme="${HOMEBREW_PREFIX:-/opt/homebrew}/share/powerlevel10k/powerlevel10k.zsh-theme"
if [[ ! -r $_p10k_theme ]]; then
  for _p10k_alt in "$HOME/powerlevel10k/powerlevel10k.zsh-theme" \
                   "${ZSH_CUSTOM:-$ZSH/custom}/themes/powerlevel10k/powerlevel10k.zsh-theme"; do
    [[ -r $_p10k_alt ]] && { _p10k_theme=$_p10k_alt; break; }
  done
  unset _p10k_alt
fi
if [[ -r $_p10k_theme ]]; then
  ZSH_THEME=""
else
  ZSH_THEME="robbyrussell"
  # oh-my-zsh treats any value other than "off" as "instant prompt active" and then
  # runs its update check even without a tty (slow); only p10k needs the setting.
  unset POWERLEVEL9K_INSTANT_PROMPT
fi

plugins=(
  git
  zsh-autosuggestions
  zsh-syntax-highlighting
  zsh-autocomplete
  bundler
)

[[ -r $ZSH/oh-my-zsh.sh ]] && source "$ZSH/oh-my-zsh.sh"

if [[ -r $_p10k_theme ]]; then
  # Pointing p10k at the repo file makes `p10k configure` write there.
  typeset -g POWERLEVEL9K_CONFIG_FILE="${DOTFILES_ZSH:-${${(%):-%x}:A:h}}/p10k.zsh"
  source "$_p10k_theme"
  [[ -r $POWERLEVEL9K_CONFIG_FILE ]] && source "$POWERLEVEL9K_CONFIG_FILE"
fi
unset _p10k_theme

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
  if [[ -o interactive ]]; then
    if [[ $OSTYPE == darwin* ]]; then
      print -u2 -r -- 'nvm: loaded from $NVM_DIR; on macOS the Homebrew install is recommended (brew install nvm) - see README "nvm"'
    else
      print -u2 -r -- 'nvm: loaded from $NVM_DIR; on this OS the upstream installer is recommended (https://github.com/nvm-sh/nvm) - see README "nvm"'
    fi
  fi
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
