# Runtime OS awareness: Linuxbrew probe, EDITOR candidates, p10k lookup, nvm notice.
source "${0:A:h}/_lib.zsh"

require_files "$REPO/zsh/zprofile" "$REPO/zsh/zshenv" "$REPO/zsh/tools.zsh"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/zsh-osrt.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/home" "$tmp/omz"
: > "$tmp/omz/oh-my-zsh.sh"

# --- zprofile: Linuxbrew candidate, macOS candidates first --------------------
zp=$(<"$REPO/zsh/zprofile")
[[ $zp == *"for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew"* ]] \
  && pass "zprofile probes Linuxbrew after the macOS candidates" \
  || fail "zprofile probes Linuxbrew after the macOS candidates"
[[ $zp == *'[[ -x $_brew ]]'* ]] && pass "zprofile keeps the -x guard" || fail "zprofile keeps the -x guard"
out=$(env -i HOME="$tmp/home" PATH=/usr/bin:/bin TERM=dumb zsh -f -c "source '$REPO/zsh/zprofile'; print ok" 2>&1)
[[ $out == *ok && -z ${out%ok} ]] && pass "zprofile still sources cleanly" || fail "zprofile still sources cleanly" "$out"

# --- zshenv: EDITOR candidate order -------------------------------------------
line=${(M)${(f)"$(<"$REPO/zsh/zshenv")"}:#for _ed in*}
expected='for _ed in /usr/local/bin/code /opt/homebrew/bin/code /usr/bin/code; do for _ed in /opt/homebrew/bin/nvim /usr/local/bin/nvim /usr/bin/nvim $HOME/.local/bin/nvim /usr/bin/vim /usr/local/bin/vim; do'
[[ "$line" == "$expected" ]] && pass "EDITOR candidates in order (VS Code first, then macOS/Linux nvim before vim)" \
  || fail "EDITOR candidates in order (VS Code first, then macOS/Linux nvim before vim)" "$line"

mkdir -p "$tmp/edhome/.local/bin"
print -r -- '#!/bin/sh' > "$tmp/edhome/.local/bin/nvim"; chmod +x "$tmp/edhome/.local/bin/nvim"
ed=$(env -i HOME="$tmp/edhome" PATH=/usr/bin:/bin zsh -f -c "source '$REPO/zsh/zshenv'; print -r -- \$EDITOR")
if [[ -x /usr/local/bin/code || -x /opt/homebrew/bin/code || -x /usr/bin/code ]]; then
  [[ $ed == */code\ --wait ]] && pass "VS Code wins over every nvim candidate" || fail "VS Code wins over every nvim candidate" "$ed"
elif [[ -x /opt/homebrew/bin/nvim || -x /usr/local/bin/nvim || -x /usr/bin/nvim ]]; then
  [[ $ed == */nvim && $ed != $tmp/* ]] && pass "system nvim still wins over ~/.local/bin/nvim" || fail "system nvim still wins over ~/.local/bin/nvim" "$ed"
else
  [[ $ed == "$tmp/edhome/.local/bin/nvim" ]] && pass "EDITOR falls back to ~/.local/bin/nvim" || fail "EDITOR falls back to ~/.local/bin/nvim" "$ed"
fi

# --- tools.zsh: p10k fallback locations ---------------------------------------
# run_p10k <home> [zsh-custom]: source tools.zsh, print the resolved theme state.
run_p10k() {
  env -i HOME="$1" PATH=/usr/bin:/bin TERM=dumb ZSH="$tmp/omz" ${2:+ZSH_CUSTOM="$2"} \
    HOMEBREW_PREFIX="$tmp/nobrew" \
    zsh -f -i -c "source '$REPO/zsh/tools.zsh'; print -r -- \"theme=[\$ZSH_THEME] loaded=[\${P10K_LOADED-unset}]\"" 2>/dev/null
}
mk_theme() { mkdir -p "${1:h}"; print -r -- "typeset -g P10K_LOADED=${2:-1}" > "$1"; }

h1="$tmp/h1"; mk_theme "$h1/powerlevel10k/powerlevel10k.zsh-theme" home
[[ $(run_p10k $h1) == *"theme=[] loaded=[home]"* ]] && pass "p10k found under ~/powerlevel10k" || fail "p10k found under ~/powerlevel10k" "$(run_p10k $h1)"

h2="$tmp/h2"; mkdir -p $h2; mk_theme "$tmp/custom/themes/powerlevel10k/powerlevel10k.zsh-theme" custom
[[ $(run_p10k $h2 $tmp/custom) == *"theme=[] loaded=[custom]"* ]] && pass "p10k found under ZSH_CUSTOM/themes" || fail "p10k found under ZSH_CUSTOM/themes" "$(run_p10k $h2 $tmp/custom)"

h3="$tmp/h3"; mkdir -p $h3; mk_theme "$h3/.oh-my-zsh/custom/themes/powerlevel10k/powerlevel10k.zsh-theme" omzdefault
[[ $(env -i HOME="$h3" PATH=/usr/bin:/bin TERM=dumb ZSH="$h3/.oh-my-zsh" HOMEBREW_PREFIX="$tmp/nobrew" zsh -f -i -c "mkdir -p \$ZSH; : > \$ZSH/oh-my-zsh.sh; source '$REPO/zsh/tools.zsh'; print -r -- loaded=\${P10K_LOADED-unset}" 2>/dev/null) == *loaded=omzdefault* ]] \
  && pass "p10k found under \$ZSH/custom when ZSH_CUSTOM is unset" || fail "p10k found under \$ZSH/custom when ZSH_CUSTOM is unset"

# Homebrew path wins over the fallbacks.
mk_theme "$tmp/brewp/share/powerlevel10k/powerlevel10k.zsh-theme" brew
r=$(env -i HOME="$h1" PATH=/usr/bin:/bin TERM=dumb ZSH="$tmp/omz" HOMEBREW_PREFIX="$tmp/brewp" zsh -f -i -c "source '$REPO/zsh/tools.zsh'; print -r -- loaded=\${P10K_LOADED-unset}" 2>/dev/null)
[[ $r == *loaded=brew* ]] && pass "Homebrew p10k still wins" || fail "Homebrew p10k still wins" "$r"

# None anywhere: robbyrussell fallback.
h4="$tmp/h4"; mkdir -p $h4
[[ $(run_p10k $h4) == *"theme=[robbyrussell] loaded=[unset]"* ]] && pass "robbyrussell fallback when no p10k exists" || fail "robbyrussell fallback when no p10k exists" "$(run_p10k $h4)"

# --- nvm notice per OS --------------------------------------------------------
mkdir -p "$tmp/nvmdir"; print -r -- 'nvm() { :; }' > "$tmp/nvmdir/nvm.sh"
nvm_err() {
  env -i HOME="$tmp/home" PATH=/usr/bin:/bin TERM=dumb ZSH="$tmp/omz" HOMEBREW_PREFIX="$tmp/nobrew" NVM_DIR="$tmp/nvmdir" \
    zsh -f -i -c "OSTYPE=$1; source '$REPO/zsh/tools.zsh'" 2>&1 >/dev/null
}
e=$(nvm_err darwin24.0)
[[ $e == *"on macOS the Homebrew install is recommended (brew install nvm)"* ]] && pass "darwin notice keeps the Homebrew text" || fail "darwin notice keeps the Homebrew text" "$e"
e=$(nvm_err linux-gnu)
[[ $e == *"https://github.com/nvm-sh/nvm"* && $e != *"brew install nvm"* ]] && pass "linux notice recommends the upstream installer" || fail "linux notice recommends the upstream installer" "$e"

finish
