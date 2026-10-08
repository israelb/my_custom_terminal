# Lazy nvm stub: Homebrew layout, upstream $NVM_DIR layout, and no nvm at all.
source "${0:A:h}/_lib.zsh"

require_files "$REPO/zsh/tools.zsh"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/zsh-nvm.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

# An empty oh-my-zsh.sh keeps sourcing tools.zsh quiet and host-independent.
mkdir -p "$tmp/omz" "$tmp/home"
: > "$tmp/omz/oh-my-zsh.sh"

stub='nvm() { print real-nvm "$@"; }'

# run_case <brew-prefix> <nvm-dir> <snippet>: source tools.zsh in a fresh
# interactive shell; stdout goes to $tmp/out, stderr to $tmp/err.
run_case() {
  env -i HOME="$tmp/home" PATH="/usr/bin:/bin" TERM=dumb ZSH="$tmp/omz" \
    HOMEBREW_PREFIX="$1" NVM_DIR="$2" \
    zsh -f -i -c "OSTYPE=darwin24.0; source '$REPO/zsh/tools.zsh'; $3" >"$tmp/out" 2>"$tmp/err"
}

# A: Homebrew layout wins, no notice.
mkdir -p "$tmp/brewA/opt/nvm"
print -r -- "$stub" > "$tmp/brewA/opt/nvm/nvm.sh"
run_case "$tmp/brewA" "$tmp/nonexistent" 'print -r -- "defined=$+functions[nvm]"'
[[ $(<"$tmp/out") == *defined=1* ]] && pass "A: stub defined for the Homebrew layout" || fail "A: stub defined for the Homebrew layout" "$(<"$tmp/out")"
[[ ! -s $tmp/err ]] && pass "A: no notice on stderr" || fail "A: no notice on stderr" "$(<"$tmp/err")"

# B: upstream layout defines the stub, prints the notice, and re-dispatches.
mkdir -p "$tmp/nvmB"
print -r -- "$stub" > "$tmp/nvmB/nvm.sh"
run_case "$tmp/nobrew" "$tmp/nvmB" 'print -r -- "defined=$+functions[nvm]"; nvm ls'
out=$(<"$tmp/out")
[[ $out == *defined=1* ]] && pass "B: stub defined for the NVM_DIR layout" || fail "B: stub defined for the NVM_DIR layout" "$out"
[[ $(<"$tmp/err") == *"brew install nvm"* ]] && pass "B: notice recommends Homebrew" || fail "B: notice recommends Homebrew" "$(<"$tmp/err")"
[[ $out == *"real-nvm ls"* ]] && pass "B: stub re-dispatches to the real nvm" || fail "B: stub re-dispatches to the real nvm" "$out"

# C: no nvm anywhere: nothing defined, nothing printed.
run_case "$tmp/nobrew" "$tmp/nonexistent" 'print -r -- "defined=$+functions[nvm]"'
[[ $(<"$tmp/out") == *defined=0* ]] && pass "C: no stub without nvm" || fail "C: no stub without nvm" "$(<"$tmp/out")"
[[ ! -s $tmp/err ]] && pass "C: silent without nvm" || fail "C: silent without nvm" "$(<"$tmp/err")"

finish
