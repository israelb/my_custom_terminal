#!/bin/sh
# Show/clear kitty's OSC 9;4 progress bar while Claude Code is working.
# Usage: claude-progress.sh on|off
# Hooks have no controlling terminal, so walk up the process tree to the
# first ancestor attached to a TTY (the claude process) and write there.

[ -n "$KITTY_WINDOW_ID" ] || exit 0 # only inside kitty
[ -z "$TMUX" ] || exit 0            # tmux would need DCS passthrough

pid=$PPID
tty=""
while [ "${pid:-1}" -gt 1 ]; do
  t=$(ps -o tty= -p "$pid" 2>/dev/null | tr -d ' ')
  case "$t" in
    "" | "??") pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ') ;;
    *) tty="/dev/$t"; break ;;
  esac
done
[ -n "$tty" ] && [ -w "$tty" ] || exit 0

case "$1" in
  on) printf '\033]9;4;3\007' >"$tty" ;; # indeterminate ("thinking")
  *)  printf '\033]9;4;0\007' >"$tty" ;; # clear
esac 2>/dev/null
exit 0
