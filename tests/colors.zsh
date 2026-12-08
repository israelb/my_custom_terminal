# Colored command output: eza for ls, bat for cat/man, Catppuccin colors for fzf.
# Each case loads aliases.zsh in a child zsh whose PATH holds only fake tools,
# so the result never depends on what the host has installed.
source "${0:A:h}/_lib.zsh"

require_files "$REPO"/zsh/{env.zsh,aliases.zsh}

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fake() {  # fake <dir> <name...>: empty executables
  mkdir -p "$1"; local d=$1 n; shift
  for n in "$@"; do print '#!/bin/sh' > "$d/$n"; chmod +x "$d/$n"; done
}
fake "$tmp/both" eza bat
fake "$tmp/debian" batcat
mkdir -p "$tmp/none"

# load <bindir> <zsh code>: source env.zsh and aliases.zsh with PATH=<bindir>:/usr/bin:/bin.
load() {
  PATH="$1:/usr/bin:/bin" zsh -f -c "source '$REPO/zsh/env.zsh'; source '$REPO/zsh/aliases.zsh'; $2" 2>&1
}

# --- with eza and bat ---
out=$(load "$tmp/both" 'print -r -- "${aliases[ls]}|${aliases[ll]}|${aliases[lt]}|${aliases[cat]}|$MANPAGER"')
IFS='|' read -r ls_a ll_a lt_a cat_a manpager <<<"$out"
[[ $ls_a == 'eza --group-directories-first --icons=auto' ]] && pass "ls -> eza with icons" || fail "ls -> eza with icons" "$ls_a"
[[ $ll_a == 'eza -lah --git --group-directories-first --icons=auto' ]] && pass "ll -> eza long view with git status" || fail "ll -> eza long view with git status" "$ll_a"
[[ $lt_a == 'eza --tree --level=2 --group-directories-first --icons=auto' ]] && pass "lt -> eza tree, two levels" || fail "lt -> eza tree, two levels" "$lt_a"
[[ $cat_a == 'bat --paging=never --style=plain' ]] && pass "cat -> bat without pager or decorations" || fail "cat -> bat without pager or decorations" "$cat_a"
[[ $manpager == "sh -c 'col -bx | bat -l man -p'" ]] && pass "MANPAGER colors man pages with bat" || fail "MANPAGER colors man pages with bat" "$manpager"

# --- Debian/Ubuntu: the bat package installs the binary as batcat ---
out=$(load "$tmp/debian" 'print -r -- "${aliases[cat]}|$MANPAGER"')
IFS='|' read -r cat_a manpager <<<"$out"
[[ $cat_a == 'batcat --paging=never --style=plain' ]] && pass "cat -> batcat on Debian" || fail "cat -> batcat on Debian" "$cat_a"
[[ $manpager == "sh -c 'col -bx | batcat -l man -p'" ]] && pass "MANPAGER uses batcat on Debian" || fail "MANPAGER uses batcat on Debian" "$manpager"

# --- neither installed: plain commands stay untouched ---
out=$(load "$tmp/none" 'print -r -- "${+aliases[ls]}${+aliases[ll]}${+aliases[lt]}${+aliases[cat]}|${MANPAGER-unset}"')
[[ $out == '0000|unset' ]] && pass "no eza/bat: ls, ll, lt, cat and MANPAGER left alone" || fail "no eza/bat: ls, ll, lt, cat and MANPAGER left alone" "$out"

# --- static color settings (env.zsh) ---
out=$(load "$tmp/none" 'print -r -- "$CLICOLOR|$BAT_THEME|$FZF_DEFAULT_OPTS"')
IFS='|' read -r clicolor bat_theme fzf_opts <<<"$out"
[[ $clicolor == 1 ]] && pass "CLICOLOR=1 colors the BSD ls fallback" || fail "CLICOLOR=1 colors the BSD ls fallback" "$clicolor"
[[ $bat_theme == ansi ]] && pass "BAT_THEME=ansi follows the Kitty palette" || fail "BAT_THEME=ansi follows the Kitty palette" "$bat_theme"
for c in 'bg+:#313244' 'hl:#f38ba8' 'prompt:#cba6f7' 'pointer:#f5e0dc' 'marker:#b4befe'; do
  [[ $fzf_opts == *"$c"* ]] && pass "FZF_DEFAULT_OPTS sets $c" || fail "FZF_DEFAULT_OPTS sets $c" "$fzf_opts"
done

# Every alias name above is still free for these: none of them is redefined elsewhere in the repo.
if grep -Eq "^\s*alias (ls|ll|lt|cat)=" "$REPO"/zsh/{env,path,tools,functions}.zsh; then
  fail "ls/ll/lt/cat are defined only in aliases.zsh"
else
  pass "ls/ll/lt/cat are defined only in aliases.zsh"
fi

finish
