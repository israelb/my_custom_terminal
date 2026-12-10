# install.sh OS detection (DOTFILES_OS=darwin|wsl|linux) in dry-run against a throwaway HOME.
# Fake sudo/apt-get/brew on PATH record any call: dry-run must never invoke them.
source "${0:A:h}/_lib.zsh"

require_files "$REPO/install.sh"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-install-os.XXXXXX") || exit 1
tmp=${tmp:A}
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/fakebin" "$tmp/calls"
for c in sudo apt apt-get brew fc-cache; do
  cat > "$tmp/fakebin/$c" <<STUB
#!/bin/sh
echo "$c \$*" >> "$tmp/calls/log"
STUB
  chmod +x "$tmp/fakebin/$c"
done

run_os() {  # run_os <os> <args...> ; fresh empty HOME each time
  local os=$1; shift
  rm -rf "$tmp/home"; mkdir -p "$tmp/home"
  env -i HOME="$tmp/home" DOTFILES_OS="$os" PATH="$tmp/fakebin:/usr/bin:/bin:/usr/sbin:/sbin" bash "$REPO/install.sh" "$@" 2>&1
}

# --- darwin: brew path and log lines unchanged ---
out=$(run_os darwin --dry-run --with-tools); rc=$?
(( rc == 0 )) && pass "darwin dry-run exits 0" || fail "darwin dry-run exits 0" "rc=$rc"
darwin_expected=(
  "would: brew install fzf" "would: brew install zoxide" "would: brew install eza" "would: brew install bat"
  "would: brew install powerlevel10k" "would: brew install gitui" "would: brew install git-delta"
  "would: brew install neovim" "would: brew install fd" "would: brew install ripgrep"
  "would: brew install tree-sitter-cli" "would: brew install --cask kitty"
  "would: download https://github.com/romkatv/powerlevel10k-media/raw/master/MesloLGS%20NF%20Regular.ttf -> $tmp/home/Library/Fonts/MesloLGS NF Regular.ttf"
  "would: link $tmp/home/.config/kitty -> $REPO/kitty"
)
miss=(); for l in $darwin_expected; do [[ $out == *"$l"* ]] || miss+=($l); done
(( ${#miss} == 0 )) && pass "darwin dry-run keeps brew, cask, fonts and kitty lines" || fail "darwin dry-run keeps brew, cask, fonts and kitty lines" "missing: ${miss[*]}"
[[ $out != *apt* && $out != *sudo* ]] && pass "darwin dry-run mentions no apt/sudo" || fail "darwin dry-run mentions no apt/sudo"

# --- wsl ---
out=$(run_os wsl --dry-run --with-tools); rc=$?
(( rc == 0 )) && pass "wsl dry-run exits 0" || fail "wsl dry-run exits 0" "rc=$rc $out"
[[ $out != *brew* ]] && pass "wsl dry-run never mentions brew" || fail "wsl dry-run never mentions brew" "$out"
for p in zsh git curl unzip build-essential fzf zoxide bat ripgrep fd-find neovim; do
  [[ $out == *"would: sudo apt-get install -y"*$p* ]] && pass "wsl dry-run plans apt package $p" || fail "wsl dry-run plans apt package $p"
done
[[ $out == *"would: git clone --depth=1 https://github.com/romkatv/powerlevel10k.git $tmp/home/powerlevel10k"* ]] \
  && pass "wsl dry-run plans the powerlevel10k clone" || fail "wsl dry-run plans the powerlevel10k clone" "$out"
for t in eza gitui git-delta tree-sitter-cli; do
  [[ $out == *"note: $t is not installed automatically"* ]] && pass "wsl dry-run notes $t is manual" || fail "wsl dry-run notes $t is manual"
done
[[ $out == *"note: install the MesloLGS NF fonts on the Windows side"* ]] && pass "wsl dry-run notes fonts belong on Windows" || fail "wsl dry-run notes fonts belong on Windows"
[[ $out != *"would: download"* ]] && pass "wsl dry-run downloads no fonts" || fail "wsl dry-run downloads no fonts"
[[ $out != *".config/kitty"*"->"* && $out == *"note: skipping kitty"* ]] && pass "wsl dry-run skips the kitty link with a note" || fail "wsl dry-run skips the kitty link with a note" "$out"
[[ $out == *"would: link $tmp/home/.config/nvim"* ]] && pass "wsl dry-run still links nvim" || fail "wsl dry-run still links nvim"
[[ ! -e $tmp/calls/log ]] && pass "wsl dry-run never runs sudo/apt/brew" || fail "wsl dry-run never runs sudo/apt/brew" "$(<$tmp/calls/log)"
[[ -z $(ls -A "$tmp/home") ]] && pass "wsl dry-run creates nothing in HOME" || fail "wsl dry-run creates nothing in HOME" "$(ls -A $tmp/home)"

# --- linux ---
out=$(run_os linux --dry-run --with-tools); rc=$?
(( rc == 0 )) && pass "linux dry-run exits 0" || fail "linux dry-run exits 0" "rc=$rc $out"
[[ $out != *brew* ]] && pass "linux dry-run never mentions brew" || fail "linux dry-run never mentions brew"
[[ $out == *"would: sudo apt-get install -y"* ]] && pass "linux dry-run plans apt" || fail "linux dry-run plans apt"
[[ $out == *"$tmp/home/.local/share/fonts/MesloLGS NF Regular.ttf"* ]] && pass "linux dry-run installs fonts in ~/.local/share/fonts" || fail "linux dry-run installs fonts in ~/.local/share/fonts" "$out"
[[ $out == *"would: fc-cache -f"* ]] && pass "linux dry-run plans fc-cache" || fail "linux dry-run plans fc-cache"
[[ $out == *"would: link $tmp/home/.config/kitty -> $REPO/kitty"* ]] && pass "linux dry-run links kitty" || fail "linux dry-run links kitty"
[[ ! -e $tmp/calls/log ]] && pass "linux dry-run never runs sudo/apt/fc-cache" || fail "linux dry-run never runs sudo/apt/fc-cache"
[[ -z $(ls -A "$tmp/home") ]] && pass "linux dry-run creates nothing in HOME" || fail "linux dry-run creates nothing in HOME"

# --- uninstall is fine on every OS ---
for os in darwin wsl linux; do
  out=$(run_os $os --dry-run --uninstall); rc=$?
  (( rc == 0 )) && pass "$os uninstall dry-run exits 0" || fail "$os uninstall dry-run exits 0" "rc=$rc $out"
done
out=$(run_os wsl --dry-run --uninstall)
[[ $out != *kitty* ]] && pass "wsl uninstall leaves kitty alone" || fail "wsl uninstall leaves kitty alone"

# --- autodetection ---
out=$(rm -rf "$tmp/home"; mkdir -p "$tmp/home"; env -i HOME="$tmp/home" WSL_DISTRO_NAME=Ubuntu PATH="$tmp/fakebin:/usr/bin:/bin" bash "$REPO/install.sh" --dry-run 2>&1)
[[ $(uname -s) != Darwin || $out == *".config/kitty"* ]] && pass "darwin host ignores WSL_DISTRO_NAME" || fail "darwin host ignores WSL_DISTRO_NAME"
out=$(env -i HOME="$tmp/home" DOTFILES_OS=bogus PATH="/usr/bin:/bin" bash "$REPO/install.sh" --dry-run 2>&1); rc=$?
(( rc != 0 )) && pass "invalid DOTFILES_OS is rejected" || fail "invalid DOTFILES_OS is rejected"

finish
