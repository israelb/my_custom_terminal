# install.sh --only <components> against a throwaway HOME. Never touches the real home directory.
source "${0:A:h}/_lib.zsh"

require_files "$REPO/install.sh"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-only.XXXXXX") || exit 1
tmp=${tmp:A}
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/repo"
cp "$REPO/install.sh" "$tmp/repo/"
cp -R "$REPO/zsh" "$REPO/git" "$REPO/kitty" "$REPO/gitui" "$REPO/nvim" "$REPO/bin" "$REPO/claude" "$tmp/repo/"
rm -f "$tmp/repo/zsh/local.zsh"

home="$tmp/home"
mkdir -p "$home"
run_install() { env -i HOME="$home" DOTFILES_OS=darwin PATH="/usr/bin:/bin:/usr/sbin:/sbin" bash "$tmp/repo/install.sh" "$@" </dev/null; }
git_includes() { HOME="$home" git config --global --get-all include.path 2>/dev/null; }

print -r -- "old zshrc" > "$home/.zshrc"

# --- --only zsh,nvim --dry-run plans only those components ---
out=$(run_install --only zsh,nvim --dry-run 2>&1); rc=$?
(( rc == 0 )) && pass "--only zsh,nvim --dry-run exits 0" || fail "--only zsh,nvim --dry-run exits 0" "rc=$rc $out"
[[ $out == *"would: link $home/.zshrc -> $tmp/repo/zsh/zshrc"* ]] && pass "--only zsh plans the zshrc link" || fail "--only zsh plans the zshrc link" "$out"
[[ $out == *"would: create zsh/local.zsh"* ]] && pass "--only zsh plans local.zsh" || fail "--only zsh plans local.zsh" "$out"
[[ $out == *"would: link $home/.config/nvim -> $tmp/repo/nvim"* ]] && pass "--only nvim plans the nvim link" || fail "--only nvim plans the nvim link" "$out"
for skipped in .config/kitty .config/gitui .local/bin/kitty-run .local/bin/claude-sessions; do
  [[ $out != *"$home/$skipped"* ]] && pass "--only zsh,nvim skips ~/$skipped" || fail "--only zsh,nvim skips ~/$skipped" "$out"
done
[[ $out != *"include.path"* ]] && pass "--only zsh,nvim skips the gitconfig include" || fail "--only zsh,nvim skips the gitconfig include" "$out"
[[ $(<"$home/.zshrc") == "old zshrc" && ! -e $home/.config ]] && pass "--only --dry-run changes nothing" || fail "--only --dry-run changes nothing"

# --- --only=<list> form is accepted ---
out=$(run_install --only=gitui --dry-run 2>&1); rc=$?
[[ $rc == 0 && $out == *"$home/.config/gitui"* && $out != *"$home/.zshrc"* ]] && pass "--only=gitui works" || fail "--only=gitui works" "rc=$rc $out"

# --- unknown component: exit 2, names it and the valid ones, changes nothing ---
out=$(run_install --only zsh,emacs 2>&1); rc=$?
(( rc == 2 )) && pass "unknown component exits 2" || fail "unknown component exits 2" "rc=$rc"
[[ $out == *"unknown component: emacs"* && $out == *"zsh kitty gitui nvim git bin claude"* ]] && pass "error names the bad and the valid components" || fail "error names the bad and the valid components" "$out"
[[ ! -L $home/.zshrc && -z $(print -l $home/.dotfiles-backup-*(N)) && ! -e $tmp/repo/zsh/local.zsh ]] \
  && pass "unknown component changes nothing" || fail "unknown component changes nothing"

# --- empty names and wildcards are rejected, never expanded against the current directory ---
for bad in 'zsh,' ',zsh' 'zsh,,nvim'; do
  out=$(run_install --only "$bad" --dry-run 2>&1); rc=$?
  (( rc == 2 )) && pass "--only '$bad' exits 2" || fail "--only '$bad' exits 2" "rc=$rc $out"
done
out=$(cd "$tmp/repo" && run_install --only 'z?h' --dry-run 2>&1); rc=$?
(( rc == 2 )) && [[ $out == *"unknown component: z?h"* ]] && pass "--only with a wildcard is not globbed" || fail "--only with a wildcard is not globbed" "rc=$rc $out"

# --- missing or empty list is rejected ---
run_install --only >/dev/null 2>&1; rc=$?
(( rc == 2 )) && pass "--only without a list exits 2" || fail "--only without a list exits 2" "rc=$rc"
run_install --only= >/dev/null 2>&1; rc=$?
(( rc == 2 )) && pass "--only= with an empty list exits 2" || fail "--only= with an empty list exits 2" "rc=$rc"

# --- real run of --only nvim links nvim alone ---
out=$(run_install --only nvim 2>&1); rc=$?
(( rc == 0 )) && pass "--only nvim exits 0" || fail "--only nvim exits 0" "rc=$rc $out"
[[ -L $home/.config/nvim && $(readlink "$home/.config/nvim") == "$tmp/repo/nvim" ]] && pass "--only nvim links ~/.config/nvim" || fail "--only nvim links ~/.config/nvim"
[[ ! -L $home/.zshrc && ! -e $home/.config/kitty && ! -e $home/.local && ! -e $tmp/repo/zsh/local.zsh ]] \
  && pass "--only nvim leaves the other components alone" || fail "--only nvim leaves the other components alone"
[[ -z $(git_includes) ]] && pass "--only nvim adds no gitconfig include" || fail "--only nvim adds no gitconfig include"

# --- full install, then --only git --uninstall removes only the include ---
run_install >/dev/null 2>&1
[[ -n $(git_includes) ]] && pass "full install adds the gitconfig include" || fail "full install adds the gitconfig include"
out=$(run_install --only git --uninstall 2>&1); rc=$?
(( rc == 0 )) && pass "--only git --uninstall exits 0" || fail "--only git --uninstall exits 0" "rc=$rc $out"
[[ -z $(git_includes) ]] && pass "--only git --uninstall removes the include" || fail "--only git --uninstall removes the include"
[[ -L $home/.zshrc && -L $home/.config/nvim && -L $home/.local/bin/kitty-run ]] \
  && pass "--only git --uninstall keeps the other links" || fail "--only git --uninstall keeps the other links"

# --- --help documents --only, --menu and the component names ---
out=$(run_install --help 2>&1)
[[ $out == *"--only"* && $out == *"--menu"* && $out == *"zsh kitty gitui nvim git bin claude"* && $out == *"Idempotent"* && $out == *"menu on a terminal"* ]] \
  && pass "--help documents --only and --menu" || fail "--help documents --only and --menu" "$out"

# --- --only claude links the theme file alone, keeping other themes in ~/.claude/themes ---
theme_dst="$home/.claude/themes/catppuccin-mocha.json"
theme_src="$tmp/repo/claude/themes/catppuccin-mocha.json"
mkdir -p "$home/.claude/themes"
rm -f "$theme_dst"  # the full install earlier in this script already linked it
print -r -- '{"name":"mine"}' > "$home/.claude/themes/mine.json"
out=$(run_install --only claude --dry-run 2>&1); rc=$?
[[ $rc == 0 && $out == *"would: link $theme_dst -> $theme_src"* && $out != *"$home/.zshrc"* ]] \
  && pass "--only claude --dry-run plans the theme link alone" || fail "--only claude --dry-run plans the theme link alone" "rc=$rc $out"
run_install --only claude >/dev/null 2>&1
[[ -L $theme_dst && $(readlink "$theme_dst") == "$theme_src" && -f $home/.claude/themes/mine.json && ! -L $home/.claude/themes ]] \
  && pass "--only claude links the theme and keeps other themes" || fail "--only claude links the theme and keeps other themes"
run_install --only claude --uninstall >/dev/null 2>&1
[[ ! -e $theme_dst && -f $home/.claude/themes/mine.json ]] \
  && pass "--only claude --uninstall removes the theme link alone" || fail "--only claude --uninstall removes the theme link alone"

# --- --only kitty --uninstall removes only kitty ---
run_install --only kitty --uninstall >/dev/null 2>&1
[[ ! -e $home/.config/kitty && -L $home/.config/gitui ]] && pass "--only kitty --uninstall removes kitty alone" || fail "--only kitty --uninstall removes kitty alone"

finish
