# Powerlevel10k prompt: theme selection, repo-local config, instant prompt.
source "${0:A:h}/_lib.zsh"

require_files "$REPO/zsh/zshrc" "$REPO/zsh/tools.zsh"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/zsh-prompt.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

# Empty oh-my-zsh.sh under the fake HOME keeps the real loader quiet and host-independent.
mkdir -p "$tmp/home/.oh-my-zsh" "$tmp/cache"
: > "$tmp/home/.oh-my-zsh/oh-my-zsh.sh"

# run_loader <brew-prefix>: source the real zsh/zshrc in a fresh interactive shell and
# print the prompt-related state on stdout.
run_loader() {
  # The inner script is a single-quoted literal: no escaped quotes, so the
  # secrets self-guard (adjacent quoted literals) cannot misread it.
  local script='source "$DOTREPO/zsh/zshrc"
print -r -- "theme=[$ZSH_THEME]"
print -r -- "loaded=[${P10K_LOADED-unset}]"
print -r -- "config=[${POWERLEVEL9K_CONFIG_FILE-unset}]"
print -r -- "instant=[${POWERLEVEL9K_INSTANT_PROMPT-unset}]"'
  env -i HOME="$tmp/home" PATH="/usr/bin:/bin" TERM=dumb XDG_CACHE_HOME="$tmp/cache" \
    HOMEBREW_PREFIX="$1" HISTFILE="$tmp/hist" DOTREPO="$REPO" \
    zsh -f -i -c "$script" 2>"$tmp/err"
}

# A: theme installed -> p10k loads, ZSH_THEME is empty, config lives in the repo.
mkdir -p "$tmp/brew/share/powerlevel10k"
print -r -- 'typeset -g P10K_LOADED=1' > "$tmp/brew/share/powerlevel10k/powerlevel10k.zsh-theme"
out=$(run_loader "$tmp/brew")
[[ $out == *'loaded=[1]'* ]] && pass "A: p10k theme file is sourced" || fail "A: p10k theme file is sourced" "$out"
[[ $out == *'theme=[]'* ]] && pass "A: ZSH_THEME is empty" || fail "A: ZSH_THEME is empty" "$out"
[[ $out == *"config=["*"/zsh/p10k.zsh]"* ]] && pass "A: config file is the repo zsh/p10k.zsh" || fail "A: config file is the repo zsh/p10k.zsh" "$out"
[[ $out == *'instant=[quiet]'* ]] && pass "A: instant prompt is quiet" || fail "A: instant prompt is quiet" "$out"

# B: theme missing -> robbyrussell fallback, nothing p10k loaded.
out=$(run_loader "$tmp/nobrew")
[[ $out == *'theme=[robbyrussell]'* ]] && pass "B: falls back to robbyrussell" || fail "B: falls back to robbyrussell" "$out"
[[ $out == *'loaded=[unset]'* ]] && pass "B: p10k not loaded" || fail "B: p10k not loaded" "$out"
# oh-my-zsh runs its update check without a tty whenever this is not off, which costs ~0.4 s.
[[ $out == *'instant=[unset]'* ]] && pass "B: instant prompt setting cleared without p10k" || fail "B: instant prompt setting cleared without p10k" "$out"

# C: config syntax, and the instant-prompt block comes first in zshrc.
first=$(grep -vE '^[[:space:]]*(#|$)|^[[:space:]]*typeset ' "$REPO/zsh/zshrc" | head -n 1)
[[ $first == *'p10k-instant-prompt-'* && $first == if* ]] && pass "C: instant-prompt block is the first executable statement of zshrc" || fail "C: instant-prompt block is the first executable statement of zshrc" "$first"
grep -q 'source .*p10k-instant-prompt' "$REPO/zsh/zshrc" && pass "C: instant-prompt source line present" || fail "C: instant-prompt source line present"

require_files "$REPO/zsh/p10k.zsh"
assert_true "C: zsh/p10k.zsh passes zsh -n" zsh -n "$REPO/zsh/p10k.zsh"

finish
