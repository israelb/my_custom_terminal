# install.sh --with-tools installs the reviewed Claude Code plugins, pinned to a commit.
# A fake `claude` on PATH records every call; nothing reaches the real Claude Code config.
source "${0:A:h}/_lib.zsh"

require_files "$REPO/install.sh"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-install-claude.XXXXXX") || exit 1
tmp=${tmp:A}
trap 'rm -rf "$tmp"' EXIT

FILETREE_SRC="data-goblin/claude-code-filetree#db2d757d6c4d4dc4c6c1140d3a7e61bf8af0ed75"
IMAGEVIEW_SRC="jarrodwatts/claude-image-view#370b8e7bc0708bebe9762e63534f7ca18bc3e802"

mkdir -p "$tmp/fakebin" "$tmp/nobrew"
# brew: every formula and cask counts as installed, so a real run touches nothing.
print -r -- '#!/bin/sh' > "$tmp/fakebin/brew"
# claude: logs its arguments; `plugin list` prints $tmp/installed; FAIL_INSTALL=1 makes install fail.
cat > "$tmp/fakebin/claude" <<STUB
#!/bin/sh
echo "claude \$*" >> "$tmp/calls"
if [ "\$1 \$2" = "plugin list" ]; then cat "$tmp/installed" 2>/dev/null; exit 0; fi
if [ "\$2" = "install" ] && [ -n "\$FAIL_INSTALL" ]; then exit 1; fi
exit 0
STUB
chmod +x "$tmp/fakebin/brew" "$tmp/fakebin/claude"

run() {  # run <extra env...> -- <install.sh args...> ; fresh HOME (fonts present) and call log
  local envs=()
  while [[ $1 != -- ]]; do envs+=("$1"); shift; done; shift
  rm -rf "$tmp/home" "$tmp/calls"; mkdir -p "$tmp/home/Library/Fonts"
  touch "$tmp/home/Library/Fonts/MesloLGS NF "{Regular,Bold,Italic,"Bold Italic"}.ttf
  env -i HOME="$tmp/home" DOTFILES_OS=darwin PATH="$tmp/fakebin:/usr/bin:/bin:/usr/sbin:/sbin" "${envs[@]}" \
    bash "$REPO/install.sh" "$@" </dev/null 2>&1
}
calls() { [[ -f $tmp/calls ]] && cat "$tmp/calls"; }

# --- dry run plans the pinned marketplaces and installs, and calls nothing ---
out=$(run -- --only claude --with-tools --dry-run); rc=$?
(( rc == 0 )) && pass "--only claude --with-tools --dry-run exits 0" || fail "--only claude --with-tools --dry-run exits 0" "rc=$rc $out"
for want in "would: claude plugin marketplace add $FILETREE_SRC" "would: claude plugin install filetree@claude-code-filetree --config work=off" \
            "would: claude plugin marketplace add $IMAGEVIEW_SRC" "would: claude plugin install image-view@claude-image-view"; do
  [[ $out == *"$want"* ]] && pass "dry-run plans: ${want#would: }" || fail "dry-run plans: ${want#would: }" "$out"
done
[[ -z $(calls) ]] && pass "dry-run never runs claude" || fail "dry-run never runs claude" "$(calls)"

# --- without --with-tools, or without the claude component, no plugin is touched ---
out=$(run -- --only claude --dry-run)
[[ $out != *"claude plugin"* ]] && pass "no plugins without --with-tools" || fail "no plugins without --with-tools" "$out"
out=$(run -- --only zsh --with-tools --dry-run)
[[ $out != *"claude plugin"* ]] && pass "no plugins when the claude component is not selected" || fail "no plugins when the claude component is not selected" "$out"

# --- a real run adds each marketplace, then installs from it ---
rm -f "$tmp/installed"
out=$(run -- --only claude --with-tools); rc=$?
expected="claude plugin list
claude plugin marketplace add $FILETREE_SRC
claude plugin install filetree@claude-code-filetree --config work=off
claude plugin marketplace add $IMAGEVIEW_SRC
claude plugin install image-view@claude-image-view"
[[ $rc == 0 && $(calls) == "$expected" ]] && pass "a real run adds the pinned marketplaces and installs in order" \
  || fail "a real run adds the pinned marketplaces and installs in order" "rc=$rc calls: $(calls) out: $out"

# --- an installed plugin is left alone ---
print -r -- "  ❯ filetree@claude-code-filetree" > "$tmp/installed"
out=$(run -- --only claude --with-tools)
[[ $out == *"ok: filetree@claude-code-filetree already installed"* && $(calls) != *"install filetree"* && $(calls) == *"install image-view@claude-image-view"* ]] \
  && pass "an installed plugin is skipped, the others still install" || fail "an installed plugin is skipped, the others still install" "calls: $(calls) out: $out"

# --- a failing install warns and the run goes on ---
rm -f "$tmp/installed"
out=$(run FAIL_INSTALL=1 -- --only claude --with-tools); rc=$?
[[ $rc == 0 && $out == *"warning: could not install filetree@claude-code-filetree"* && $(calls) == *"install image-view@claude-image-view"* ]] \
  && pass "a failed plugin install warns and the run continues" || fail "a failed plugin install warns and the run continues" "rc=$rc $out"

# --- no claude on PATH: a note, nothing else ---
mv "$tmp/fakebin/claude" "$tmp/claude.off"
out=$(run -- --only claude --with-tools); rc=$?
[[ $rc == 0 && $out == *"note: claude not on PATH; skipping the Claude Code plugins"* ]] \
  && pass "without claude on PATH the plugins are skipped with a note" || fail "without claude on PATH the plugins are skipped with a note" "rc=$rc $out"
mv "$tmp/claude.off" "$tmp/fakebin/claude"

# --- --help names the plugins step ---
out=$(run -- --help)
[[ $out == *"Claude Code plugins"* ]] && pass "--help documents the Claude Code plugins" || fail "--help documents the Claude Code plugins" "$out"

finish
