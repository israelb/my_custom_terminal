# git/gitconfig (delta pager) and its non-destructive installation via include.path.
source "${0:A:h}/_lib.zsh"

require_files "$REPO/git/gitconfig" "$REPO/install.sh" "$REPO/kitty/kitty.conf"
cfg="$REPO/git/gitconfig"

listing=$(git config -f "$cfg" --list 2>&1) && pass "git/gitconfig parses" || fail "git/gitconfig parses" "$listing"
for kv in core.pager=delta 'interactive.difffilter=delta --color-only' delta.navigate=true delta.line-numbers=true merge.conflictstyle=zdiff3 diff.colormoved=default; do
  [[ $listing == *$kv* ]] && pass "gitconfig has $kv" || fail "gitconfig has $kv"
done
[[ $listing == *user.* ]] && fail "gitconfig holds no identity" || pass "gitconfig holds no identity"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-git.XXXXXX") || exit 1
tmp=${tmp:A}
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/repo" "$tmp/home"
cp "$REPO/install.sh" "$tmp/repo/"
cp -R "$REPO/zsh" "$REPO/git" "$REPO/kitty" "$REPO/gitui" "$REPO/nvim" "$tmp/repo/"
rm -f "$tmp/repo/zsh/local.zsh"
home="$tmp/home"
run_install() { env -i HOME="$home" DOTFILES_OS=darwin PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin" bash "$tmp/repo/install.sh" "$@"; }
gcfg() { env -i HOME="$home" PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin" git config --global "$@"; }

# An existing identity must survive.
print -r -- '[user]
	name = Test User
[core]
	editor = vim' > "$home/.gitconfig"

run_install --dry-run >/dev/null 2>&1
[[ -z $(gcfg --get-all include.path) ]] && pass "dry-run adds no include" || fail "dry-run adds no include"

run_install >/dev/null 2>&1 || fail "first install exits 0"
run_install >/dev/null 2>&1 || fail "second install exits 0"
n=$(gcfg --get-all include.path | grep -Fxc "$tmp/repo/git/gitconfig")
[[ $n == 1 ]] && pass "include path present exactly once after two runs" || fail "include path present exactly once after two runs" "count=$n"
# gitui prefers core.editor over $EDITOR; the include (appended last) must win over a
# user's older `editor = vim` so `e` opens VS Code everywhere.
ed=$(gcfg --includes --get core.editor)
[[ $ed == "code --wait" ]] && pass "core.editor resolves to code --wait through the include" || fail "core.editor resolves to code --wait through the include" "core.editor='$ed'"
[[ $(gcfg user.name) == "Test User" ]] && pass "existing identity preserved" || fail "existing identity preserved"
[[ $(gcfg --includes core.pager) == delta ]] && pass "delta pager effective through the include" || fail "delta pager effective through the include"
[[ -L $home/.config/kitty && $(readlink "$home/.config/kitty") == "$tmp/repo/kitty" ]] \
  && pass "~/.config/kitty -> repo kitty/" || fail "~/.config/kitty -> repo kitty/" "$(ls -ld "$home/.config/kitty" 2>&1)"
[[ -L $home/.config/gitui && $(readlink "$home/.config/gitui") == "$tmp/repo/gitui" ]] \
  && pass "~/.config/gitui -> repo gitui/" || fail "~/.config/gitui -> repo gitui/" "$(ls -ld "$home/.config/gitui" 2>&1)"
[[ -L $home/.config/nvim && $(readlink "$home/.config/nvim") == "$tmp/repo/nvim" ]] \
  && pass "~/.config/nvim -> repo nvim/" || fail "~/.config/nvim -> repo nvim/" "$(ls -ld "$home/.config/nvim" 2>&1)"

run_install --uninstall >/dev/null 2>&1 || fail "uninstall exits 0"
[[ -z $(gcfg --get-all include.path) ]] && pass "uninstall removes the include" || fail "uninstall removes the include"
[[ $(gcfg user.name) == "Test User" ]] && pass "uninstall keeps the identity" || fail "uninstall keeps the identity"
[[ ! -e $home/.config/kitty && ! -L $home/.config/kitty ]] && pass "uninstall removes the kitty link" || fail "uninstall removes the kitty link"
[[ ! -e $home/.config/nvim && ! -L $home/.config/nvim ]] && pass "uninstall removes the nvim link" || fail "uninstall removes the nvim link"

finish
