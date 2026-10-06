# Kitty config: font, splits layout, gitui hotkey, theme, no Ghostty leftovers.
source "${0:A:h}/_lib.zsh"

require_files "$REPO"/kitty/{kitty.conf,theme.conf,README.md,sessions/default.conf}
conf="$REPO/kitty/kitty.conf"

grep -Eq '^font_family +MesloLGS NF$' "$conf" && pass "font_family is MesloLGS NF" || fail "font_family is MesloLGS NF"
grep -Eq '^enabled_layouts +.*splits' "$conf" && pass "enabled_layouts includes splits" || fail "enabled_layouts includes splits"
line=$(grep -E '^map +cmd\+g +launch ' "$conf")
if [[ $line == *--location=vsplit* && $line == *--cwd=current* && $line == *'gitui --watcher'* ]]; then
  pass "cmd+g opens gitui --watcher in a vsplit in the current cwd"
else
  fail "cmd+g opens gitui --watcher in a vsplit in the current cwd" "$line"
fi
grep -Eq '^map +cmd\+shift\+g +combine .*new_tab_with_cwd.*gitui --watcher' "$conf" \
  && pass "cmd+shift+g opens a tab already split with gitui" || fail "cmd+shift+g opens a tab already split with gitui"
grep -Eq '^include +theme\.conf$' "$conf" && pass "kitty.conf includes theme.conf" || fail "kitty.conf includes theme.conf"
grep -Eq '^startup_session +sessions/default\.conf$' "$conf" && pass "startup_session points at sessions/default.conf" || fail "startup_session points at sessions/default.conf"
grep -Eq '^save_as_session|^map .* save_as_session ' "$conf" && pass "a hotkey saves the session" || fail "a hotkey saves the session"
grep -Eq '^(foreground|background) +#' "$REPO/kitty/theme.conf" && pass "theme sets foreground/background" || fail "theme sets foreground/background"
if grep -rqi ghostty "$REPO/kitty"; then fail "no ghostty strings in kitty/"; else pass "no ghostty strings in kitty/"; fi

grep -Fq 'path_append_if_dir /Applications/kitty.app/Contents/MacOS' "$REPO/zsh/path.zsh" && pass "kitty.app dir is a guarded PATH entry" || fail "kitty.app dir is a guarded PATH entry"

# aliases: gu opens gitui with the watcher
source "$REPO/zsh/aliases.zsh"
[[ ${aliases[gu]} == 'gitui --watcher' ]] && pass "alias gu -> gitui --watcher" || fail "alias gu -> gitui --watcher"

finish
