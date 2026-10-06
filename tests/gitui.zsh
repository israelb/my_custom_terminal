#!/usr/bin/env zsh
# gitui theme: readable command bar on the Catppuccin palette used by kitty/theme.conf.
source "${0:A:h}/_lib.zsh"
t="$REPO/gitui/theme.ron"
[[ -f $t ]] && pass "gitui/theme.ron exists" || fail "gitui/theme.ron exists"
for k in cmdbar_bg command_fg disabled_fg selection_bg selection_fg; do
  grep -qE "^\s*$k:\s*Some\(" "$t" 2>/dev/null && pass "theme overrides $k" || fail "theme overrides $k"
done
# Patch format: only overrides, each wrapped in Some(...); no bare named colors left.
! grep -qE '^\s*[a-z_]+:\s*[A-Z][a-zA-Z]+\s*,' "$t" 2>/dev/null && pass "theme uses the Some(...) patch format" || fail "theme uses the Some(...) patch format"
finish
