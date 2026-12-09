# install.sh interactive menu, driven through --menu with answers on stdin.
# Throwaway HOME and repo copy; never touches the real home directory.
source "${0:A:h}/_lib.zsh"

require_files "$REPO/install.sh"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-menu.XXXXXX") || exit 1
tmp=${tmp:A}
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/repo"
cp "$REPO/install.sh" "$tmp/repo/"
cp -R "$REPO/zsh" "$REPO/git" "$REPO/kitty" "$REPO/gitui" "$REPO/nvim" "$REPO/bin" "$REPO/claude" "$tmp/repo/"
rm -f "$tmp/repo/zsh/local.zsh"

home="$tmp/home"
mkdir -p "$home"
# menu <answers> [args...]: run install.sh with the answers (one per line) on stdin.
menu() {
  local answers="$1"; shift
  print -rn -- "$answers" | env -i HOME="$home" DOTFILES_OS=darwin PATH="/usr/bin:/bin:/usr/sbin:/sbin" bash "$tmp/repo/install.sh" "$@"
}
untouched() { [[ ! -L $home/.zshrc && ! -e $home/.config && ! -e $home/.local && ! -e $home/.claude && ! -e $tmp/repo/zsh/local.zsh && -z $(print -l $home/.dotfiles-backup-*(N)) ]]; }

# --- the menu lists every component, all selected by default ---
out=$(menu $'q\n' --menu 2>&1); rc=$?
(( rc == 0 )) && pass "quit exits 0" || fail "quit exits 0" "rc=$rc $out"
miss=()
for c in zsh kitty gitui nvim git bin claude; do [[ $out == *"[x] $c"* ]] || miss+=($c); done
(( ${#miss} == 0 )) && pass "menu lists every component selected" || fail "menu lists every component selected" "missing: ${miss[*]} $out"
[[ $out == *"cancelled: nothing changed"* ]] && untouched && pass "quit changes nothing" || fail "quit changes nothing" "$out"

# --- toggling and preview mode print the equivalent command and run it ---
out=$(menu $'2\n3\n5\n6\n7\nm\nc\ny\n' --menu 2>&1); rc=$?
(( rc == 0 )) && pass "menu preview exits 0" || fail "menu preview exits 0" "rc=$rc $out"
[[ $out == *"./install.sh --only zsh,nvim --dry-run"* ]] && pass "menu prints the equivalent command" || fail "menu prints the equivalent command" "$out"
[[ $out == *"would: link $home/.zshrc"* && $out == *"would: link $home/.config/nvim"* && $out != *"$home/.config/kitty"* ]] \
  && pass "menu preview plans only the selected components" || fail "menu preview plans only the selected components" "$out"
untouched && pass "menu preview changes nothing" || fail "menu preview changes nothing"

# --- declining the confirmation changes nothing ---
out=$(menu $'c\nn\n' --menu 2>&1); rc=$?
(( rc == 0 )) && [[ $out == *"cancelled: nothing changed"* ]] && untouched \
  && pass "declining the confirmation changes nothing" || fail "declining the confirmation changes nothing" "rc=$rc $out"

# --- end of input cancels instead of looping forever ---
out=$(menu '' --menu 2>&1); rc=$?
(( rc == 0 )) && [[ $out == *"cancelled: nothing changed"* ]] && untouched \
  && pass "end of input cancels" || fail "end of input cancels" "rc=$rc $out"

# --- an empty selection cannot continue ---
out=$(menu $'1\n2\n3\n4\n5\n6\n7\nc\nq\n' --menu 2>&1); rc=$?
(( rc == 0 )) && [[ $out == *"select at least one component"* ]] && untouched \
  && pass "empty selection is refused" || fail "empty selection is refused" "rc=$rc $out"

# --- an unknown choice is reported and the menu keeps going ---
out=$(menu $'z\nq\n' --menu 2>&1); rc=$?
(( rc == 0 )) && [[ $out == *"unknown choice: z"* ]] && pass "unknown choice is reported" || fail "unknown choice is reported" "rc=$rc $out"

# --- tools toggle adds --with-tools ---
out=$(menu $'t\nm\nc\ny\n' --menu 2>&1); rc=$?
[[ $rc == 0 && $out == *"./install.sh --dry-run --with-tools"* && $out == *"would: brew install"* ]] \
  && pass "tools toggle adds --with-tools" || fail "tools toggle adds --with-tools" "rc=$rc $out"

# --- confirmed install of nvim alone ---
out=$(menu $'1\n2\n3\n5\n6\n7\nc\ny\n' --menu 2>&1); rc=$?
(( rc == 0 )) && [[ $out == *"./install.sh --only nvim"* ]] && pass "menu install prints --only nvim" || fail "menu install prints --only nvim" "rc=$rc $out"
[[ -L $home/.config/nvim && ! -L $home/.zshrc && ! -e $home/.local ]] && pass "menu install links nvim alone" || fail "menu install links nvim alone"

# --- uninstall mode ---
out=$(menu $'1\n2\n3\n5\n6\n7\nm\nm\nt\nc\ny\n' --menu 2>&1); rc=$?
(( rc == 0 )) && [[ $out == *"./install.sh --only nvim --uninstall"* && $out != *"--with-tools"* ]] \
  && pass "uninstall mode prints --uninstall without --with-tools" || fail "uninstall mode prints --uninstall without --with-tools" "rc=$rc $out"
[[ ! -e $home/.config/nvim ]] && pass "menu uninstall removes the nvim link" || fail "menu uninstall removes the nvim link"

# --- flags given with --menu become its starting values ---
out=$(menu $'c\ny\n' --menu --only gitui --dry-run 2>&1); rc=$?
[[ $rc == 0 && $out == *"./install.sh --only gitui --dry-run"* ]] && pass "--menu starts from the given flags" || fail "--menu starts from the given flags" "rc=$rc $out"

# --- without a terminal and without --menu it never prompts ---
out=$(menu $'q\n' --dry-run 2>&1); rc=$?
[[ $rc == 0 && $out != *"[x] zsh"* && $out == *"dry run complete"* ]] && pass "no TTY and no --menu: no prompt" || fail "no TTY and no --menu: no prompt" "rc=$rc $out"

# --- with a terminal and no arguments the menu opens (macOS script(1) provides the pty) ---
if [[ $OSTYPE == darwin* ]]; then
  out=$(print -rn -- $'q\n' | env -i HOME="$home" DOTFILES_OS=darwin PATH="/usr/bin:/bin:/usr/sbin:/sbin" TERM=dumb \
    script -q /dev/null bash "$tmp/repo/install.sh" 2>&1); rc=$?
  [[ $rc == 0 && $out == *"[x] zsh"* && $out == *"cancelled: nothing changed"* ]] \
    && pass "TTY with no arguments opens the menu" || fail "TTY with no arguments opens the menu" "rc=$rc $out"
else
  pass "TTY menu check skipped (script(1) syntax is macOS-specific)"
fi

finish
