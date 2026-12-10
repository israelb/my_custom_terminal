# install.sh against a throwaway HOME. Never touches the real home directory.
source "${0:A:h}/_lib.zsh"

require_files "$REPO/install.sh"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-install.XXXXXX") || exit 1
tmp=${tmp:A}
trap 'rm -rf "$tmp"' EXIT

# Hermetic copy of the repo so local.zsh creation does not touch the real checkout.
mkdir -p "$tmp/repo"
cp "$REPO/install.sh" "$tmp/repo/"
cp -R "$REPO/zsh" "$tmp/repo/zsh"
cp -R "$REPO/git" "$REPO/kitty" "$REPO/gitui" "$REPO/nvim" "$REPO/bin" "$REPO/claude" "$tmp/repo/"
rm -f "$tmp/repo/zsh/local.zsh"

home="$tmp/home"
mkdir -p "$home"
run_install() { env -i HOME="$home" DOTFILES_OS=darwin PATH="/usr/bin:/bin:/usr/sbin:/sbin" bash "$tmp/repo/install.sh" "$@"; }

# Pre-existing regular files must be backed up, not destroyed.
print -r -- "old zshrc" > "$home/.zshrc"
print -r -- "old zprofile" > "$home/.zprofile"

# --- dry run changes nothing ---
out=$(run_install --dry-run 2>&1); rc=$?
(( rc == 0 )) && pass "dry-run exits 0" || fail "dry-run exits 0" "rc=$rc $out"
[[ ! -L $home/.zshrc && $(<"$home/.zshrc") == "old zshrc" ]] && pass "dry-run leaves ~/.zshrc untouched" || fail "dry-run leaves ~/.zshrc untouched"
[[ ! -e $tmp/repo/zsh/local.zsh ]] && pass "dry-run does not create local.zsh" || fail "dry-run does not create local.zsh"
[[ -z $(print -l $home/.dotfiles-backup-*(N)) ]] && pass "dry-run creates no backup dir" || fail "dry-run creates no backup dir"
# --- dry-run plans the kitty link and the gitconfig include ---
[[ $out == *"would: link $home/.config/kitty -> $tmp/repo/kitty"* ]] && pass "dry-run plans the kitty link" || fail "dry-run plans the kitty link" "$out"
[[ $out == *"would: link $home/.config/gitui -> $tmp/repo/gitui"* ]] && pass "dry-run plans the gitui link" || fail "dry-run plans the gitui link" "$out"
[[ $out == *"would: link $home/.config/nvim -> $tmp/repo/nvim"* ]] && pass "dry-run plans the nvim link" || fail "dry-run plans the nvim link" "$out"
for b in kitty-run claude-sessions; do
  [[ $out == *"would: link $home/.local/bin/$b -> $tmp/repo/bin/$b"* ]] && pass "dry-run plans the $b link" || fail "dry-run plans the $b link" "$out"
done
[[ ! -e $home/.local ]] && pass "dry-run does not create ~/.local" || fail "dry-run does not create ~/.local"
[[ $out == *"would: git config --global --add include.path"* ]] && pass "dry-run plans the gitconfig include" || fail "dry-run plans the gitconfig include"

[[ $out == *"would"* ]] && pass "dry-run describes planned actions" || fail "dry-run describes planned actions" "$out"

# --- real run ---
out=$(run_install 2>&1); rc=$?
(( rc == 0 )) && pass "install exits 0" || fail "install exits 0" "rc=$rc $out"
for pair in zshenv:.zshenv zprofile:.zprofile zshrc:.zshrc; do
  src=${pair%%:*}; dst=${pair##*:}
  if [[ -L $home/$dst && $(readlink "$home/$dst") == "$tmp/repo/zsh/$src" ]]; then
    pass "~/$dst -> repo zsh/$src"
  else
    fail "~/$dst -> repo zsh/$src" "$(ls -ld "$home/$dst" 2>&1)"
  fi
done
backups=(${(f)"$(print -l $home/.dotfiles-backup-*(N/))"})
(( ${#backups} == 1 )) && pass "exactly one backup dir" || fail "exactly one backup dir" "${#backups}"
[[ $(<"${backups[1]}/.zshrc") == "old zshrc" && $(<"${backups[1]}/.zprofile") == "old zprofile" ]] \
  && pass "old files preserved in backup" || fail "old files preserved in backup"
for b in kitty-run claude-sessions; do
  if [[ -L $home/.local/bin/$b && $(readlink "$home/.local/bin/$b") == "$tmp/repo/bin/$b" && -x $tmp/repo/bin/$b ]]; then
    pass "~/.local/bin/$b -> repo bin/$b (executable)"
  else
    fail "~/.local/bin/$b -> repo bin/$b (executable)" "$(ls -ld "$home/.local/bin/$b" 2>&1)"
  fi
done
[[ -f $tmp/repo/zsh/local.zsh ]] && pass "local.zsh created from example" || fail "local.zsh created from example"

# --- idempotent second run ---
print -r -- "my secret override" >> "$tmp/repo/zsh/local.zsh"
out=$(run_install 2>&1); rc=$?
(( rc == 0 )) && pass "second run exits 0" || fail "second run exits 0" "rc=$rc $out"
backups2=(${(f)"$(print -l $home/.dotfiles-backup-*(N/))"})
(( ${#backups2} == 1 )) && pass "second run creates no new backup" || fail "second run creates no new backup" "${#backups2}"
grep -q "my secret override" "$tmp/repo/zsh/local.zsh" && pass "existing local.zsh is never overwritten" || fail "existing local.zsh is never overwritten"
[[ -L $home/.zshrc ]] && pass "symlinks still in place" || fail "symlinks still in place"

# --- --with-tools in dry-run lists the packages and installs nothing ---
out=$(run_install --dry-run --with-tools 2>&1); rc=$?
(( rc == 0 )) && pass "--with-tools --dry-run exits 0" || fail "--with-tools --dry-run exits 0" "rc=$rc"
miss=()
[[ $out == *'would: nvim --headless "+Lazy! sync" +qa'* ]] && pass "--with-tools plans the headless plugin sync" || fail "--with-tools plans the headless plugin sync" "$out"
for pkg in fzf zoxide eza bat powerlevel10k gitui git-delta neovim fd ripgrep tree-sitter-cli 'cask kitty' 'MesloLGS NF Regular.ttf' 'MesloLGS NF Bold.ttf' 'MesloLGS NF Italic.ttf' 'MesloLGS NF Bold Italic.ttf'; do [[ $out == *$pkg* ]] || miss+=($pkg); done
[[ $out == *starship* ]] && miss+=(starship-should-be-gone)
(( ${#miss} == 0 )) && pass "--with-tools lists all packages" || fail "--with-tools lists all packages" "missing: ${miss[*]}"

# --- unknown flag is rejected ---
run_install --bogus >/dev/null 2>&1 && fail "unknown flag rejected" || pass "unknown flag rejected"

# --- uninstall restores the originals ---
out=$(run_install --uninstall 2>&1); rc=$?
(( rc == 0 )) && pass "uninstall exits 0" || fail "uninstall exits 0" "rc=$rc $out"
[[ ! -L $home/.zshrc && $(<"$home/.zshrc") == "old zshrc" ]] && pass "uninstall restores ~/.zshrc" || fail "uninstall restores ~/.zshrc"
[[ ! -L $home/.zprofile && $(<"$home/.zprofile") == "old zprofile" ]] && pass "uninstall restores ~/.zprofile" || fail "uninstall restores ~/.zprofile"
[[ ! -e $home/.zshenv && ! -L $home/.zshenv ]] && pass "uninstall removes ~/.zshenv link (nothing to restore)" || fail "uninstall removes ~/.zshenv link"
[[ ! -e $home/.local/bin/kitty-run && ! -L $home/.local/bin/kitty-run && ! -L $home/.local/bin/claude-sessions ]] \
  && pass "uninstall removes the bin links" || fail "uninstall removes the bin links"
run_install --uninstall >/dev/null 2>&1 && pass "uninstall is idempotent" || fail "uninstall is idempotent"

finish
