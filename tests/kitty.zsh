# Kitty config: font, splits layout, gitui hotkey, theme, no Ghostty leftovers.
source "${0:A:h}/_lib.zsh"

require_files "$REPO"/kitty/{kitty.conf,theme.conf,README.md,sessions/default.conf}
conf="$REPO/kitty/kitty.conf"

grep -Eq '^font_family +MesloLGS NF$' "$conf" && pass "font_family is MesloLGS NF" || fail "font_family is MesloLGS NF"
grep -Eq '^enabled_layouts +.*splits' "$conf" && pass "enabled_layouts includes splits" || fail "enabled_layouts includes splits"
grep -Eq '^map +cmd\+n +new_os_window_with_cwd$' "$conf" \
  && pass "cmd+n opens a new OS window in the current cwd" \
  || fail "cmd+n opens a new OS window in the current cwd"
grep -Eq '^tab_title_template +.*\{index\}' "$conf" \
  && pass "tab titles show the goto_tab number" \
  || fail "tab titles show the goto_tab number"
# Tab dot only on a bell (something asks for attention), never on mere output:
# programs that redraw on their own (Claude Code, gitui --watcher) would keep it lit.
grep -Eq '^bell_on_tab +"●"$' "$conf" \
  && pass "bell_on_tab marks tabs whose unfocused window rang the bell" \
  || fail "bell_on_tab marks tabs whose unfocused window rang the bell"
grep -Eq '^tab_title_template +.*\{fmt\.fg\.red\}\{bell_symbol\}\{fmt\.fg\.tab\}' "$conf" \
  && pass "bell symbol is colored red and the tab color is restored" \
  || fail "bell symbol is colored red and the tab color is restored"
grep -Eq '^(tab_activity_symbol +[^n]|tab_title_template +.*\{activity_symbol\})' "$conf" \
  && fail "output alone does not mark a tab (no activity symbol)" \
  || pass "output alone does not mark a tab (no activity symbol)"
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
grep -Eq '^map +cmd\+alt\+s +save_as_session ' "$conf" && pass "cmd+alt+s saves the session" || fail "cmd+alt+s saves the session"
grep -Eq '^map +cmd\+shift\+s( |$)' "$conf" && fail "cmd+shift+s is no longer mapped" || pass "cmd+shift+s is no longer mapped"
grep -Eq '^map +cmd\+alt\+r +start_resizing_window( |$)' "$conf" && pass "cmd+alt+r starts interactive window resize" || fail "cmd+alt+r starts interactive window resize"
grep -Eq '^confirm_os_window_close +-1$' "$conf" && pass "confirm_os_window_close is -1" || fail "confirm_os_window_close is -1"

# Overlays go through the kitty-run guard so a missing tool leaves a message.
line=$(grep -E '^map +cmd\+shift\+r +launch ' "$conf")
if [[ $line == *--type=overlay* && $line == *--cwd=current* && $line == *'kitty-run gitui --watcher'* ]]; then
  pass "cmd+shift+r opens a guarded gitui overlay"
else
  fail "cmd+shift+r opens a guarded gitui overlay" "$line"
fi
line=$(grep -E '^map +cmd\+shift\+c +launch ' "$conf")
if [[ $line == *--type=overlay* && $line == *'kitty-run claude-sessions'* ]]; then
  pass "cmd+shift+c opens the session picker overlay"
else
  fail "cmd+shift+c opens the session picker overlay" "$line"
fi
line=$(grep -E '^map +cmd\+shift\+e +kitten hints ' "$conf")
if [[ $line == *--type=linenum* && $line == *--program=@* && $line == *--linenum-action=self* && $line == *'@{path}#L{line}'* ]]; then
  pass "cmd+shift+e copies @path#Lline via hints"
else
  fail "cmd+shift+e copies @path#Lline via hints" "$line"
fi
for k in cmd+g cmd+shift+g; do
  line=$(grep -E "^map +${k//+/\\+} +" "$conf")
  [[ $line == *'kitty-run gitui'* ]] && pass "$k launches gitui through kitty-run" || fail "$k launches gitui through kitty-run" "$line"
done
grep -Eq '^allow_remote_control +socket-only$' "$conf" && pass "remote control limited to the socket" || fail "remote control limited to the socket"
grep -Eq '^listen_on +unix:/tmp/kitty-\{kitty_pid\}$' "$conf" && pass "listen_on uses a per-pid unix socket" || fail "listen_on uses a per-pid unix socket"
grep -Eq '^ +"\$HOME/\.local/bin" *\\?$|^path_prepend_if_dir +"\$HOME/\.local/bin"' "$REPO/zsh/path.zsh" && pass "~/.local/bin is a guarded PATH entry" || fail "~/.local/bin is a guarded PATH entry"
grep -Eq '^(foreground|background) +#' "$REPO/kitty/theme.conf" && pass "theme sets foreground/background" || fail "theme sets foreground/background"
if grep -rqi ghostty "$REPO/kitty"; then fail "no ghostty strings in kitty/"; else pass "no ghostty strings in kitty/"; fi

grep -Fq 'path_append_if_dir /Applications/kitty.app/Contents/MacOS' "$REPO/zsh/path.zsh" && pass "kitty.app dir is a guarded PATH entry" || fail "kitty.app dir is a guarded PATH entry"

# aliases: gu opens gitui with the watcher
source "$REPO/zsh/aliases.zsh"
[[ ${aliases[gu]} == 'gitui --watcher' ]] && pass "alias gu -> gitui --watcher" || fail "alias gu -> gitui --watcher"
[[ ${aliases[cs]} == 'claude-sessions' ]] && pass "alias cs -> claude-sessions" || fail "alias cs -> claude-sessions"

# Neovim hotkeys, mirroring the gitui ones (Cmd+G split / Cmd+Shift+R overlay).
grep -qE '^map cmd\+e +launch --location=vsplit --cwd=current .*kitty-run nvim \.$' "$conf" && pass "cmd+e opens nvim on the project dir in a split" || fail "cmd+e opens nvim on the project dir in a split"
grep -qE '^map cmd\+alt\+e +launch --type=overlay --cwd=current .*kitty-run nvim \.$' "$conf" && pass "cmd+alt+e opens nvim on the project dir in an overlay" || fail "cmd+alt+e opens nvim on the project dir in an overlay"

# Cmd+Enter opens a new window in the active window's directory (kitty's default new_window does not).
grep -qE '^map cmd\+enter +launch --cwd=current$' "$conf" && pass "cmd+enter opens a window in the current directory" || fail "cmd+enter opens a window in the current directory"

# Selecting text with the mouse copies it to the macOS clipboard (no Cmd+C needed).
grep -qE '^copy_on_select +clipboard$' "$conf" && pass "copy_on_select clipboard" || fail "copy_on_select clipboard"

# Cmd+F: iTerm-style incremental search via the vendored kitty-kitten-search.
require_files "$REPO"/kitty/kitty_search/{search.py,scroll_mark.py,LICENSE}
line=$(grep -E '^map +cmd\+f +launch ' "$conf")
if [[ $line == *--allow-remote-control* && $line == *'kitty +kitten kitty_search/search.py @active-kitty-window-id'* ]]; then
  pass "cmd+f opens the incremental search kitten"
else
  fail "cmd+f opens the incremental search kitten" "$line"
fi

# Quick access terminal (iTerm-style hotkey window), dropped from the top edge.
qat="$REPO/kitty/quick-access-terminal.conf"
require_files "$qat"
grep -Eq '^edge +top$' "$qat" && pass "quick access terminal drops from the top" || fail "quick access terminal drops from the top"
grep -Eq '^hide_on_focus_loss +yes$' "$qat" && pass "quick access terminal hides on focus loss" || fail "quick access terminal hides on focus loss"

# Claude Code hook: OSC 9;4 progress bar while the agent works; a silent no-op outside kitty or inside tmux.
prog="$REPO/kitty/claude-progress.sh"
require_files "$prog"
[[ -x $prog ]] && pass "claude-progress.sh is executable" || fail "claude-progress.sh is executable"
out=$(env -u KITTY_WINDOW_ID -u TMUX "$prog" on </dev/null 2>&1); rc=$?
[[ $rc -eq 0 && -z $out ]] && pass "claude-progress.sh is a silent no-op outside kitty" || fail "claude-progress.sh is a silent no-op outside kitty" "rc=$rc out=$out"
out=$(KITTY_WINDOW_ID=1 TMUX=/tmp/x "$prog" on </dev/null 2>&1); rc=$?
[[ $rc -eq 0 && -z $out ]] && pass "claude-progress.sh is a silent no-op inside tmux" || fail "claude-progress.sh is a silent no-op inside tmux" "rc=$rc out=$out"

finish
