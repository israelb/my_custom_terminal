# Claude Code custom theme (claude/themes/*.json), checked against the format in
# https://code.claude.com/docs/en/terminal-config.md ("Create a custom theme").
source "${0:A:h}/_lib.zsh"

theme="$REPO/claude/themes/catppuccin-mocha.json"
require_files "$theme"

if ! (( $+commands[python3] )); then
  fail "python3 is needed to parse the theme JSON"
  finish
fi

# Unknown tokens and invalid colors are silently ignored by Claude Code, so a typo
# would paint nothing: every override must be a documented token with a #rrggbb color.
check() {
  python3 - "$theme" "$1" <<'PY'
import json, re, sys
path, what = sys.argv[1], sys.argv[2]
data = json.load(open(path))
o = data.get("overrides", {})
colors = ["red", "blue", "green", "yellow", "purple", "orange", "pink", "cyan"]
rainbow = ["red", "orange", "yellow", "green", "blue", "indigo", "violet"]
known = set("""claude text inverseText inactive subtle suggestion permission remember
success error warning merged promptBorder planMode autoAccept bashBorder ide fastMode
effortUltra diffAdded diffRemoved diffAddedDimmed diffRemovedDimmed diffAddedWord
diffRemovedWord userMessageBackground userMessageBackgroundHover bashMessageBackgroundColor
memoryBackgroundColor selectionBg composerSidebarBackground rate_limit_fill rate_limit_empty
briefLabelYou briefLabelClaude claudeShimmer warningShimmer permissionShimmer
promptBorderShimmer inactiveShimmer fastModeShimmer""".split())
known |= {c + "_FOR_SUBAGENTS_ONLY" for c in colors}
known |= {"rainbow_" + c for c in rainbow} | {"rainbow_" + c + "_shimmer" for c in rainbow}
if what == "base":
    ok = data.get("base") in ["dark", "light", "dark-daltonized", "light-daltonized", "dark-ansi", "light-ansi"]
elif what == "name":
    ok = data.get("name") == "Catppuccin Mocha"
elif what == "tokens":
    bad = sorted(set(o) - known); print(" ".join(bad)); ok = not bad and len(o) > 0
elif what == "colors":
    bad = sorted(k for k, v in o.items() if not re.fullmatch(r"#[0-9a-f]{6}", v)); print(" ".join(bad)); ok = not bad
elif what == "palette":
    # Matches kitty/theme.conf (Catppuccin Mocha): background, foreground, accent.
    ok = o.get("inverseText") == "#1e1e2e" and o.get("text") == "#cdd6f4" and o.get("claude") == "#cba6f7"
sys.exit(0 if ok else 1)
PY
}

out=$(check base 2>&1) && pass "theme base is a documented preset" || fail "theme base is a documented preset" "$out"
out=$(check name 2>&1) && pass "theme is named Catppuccin Mocha in /theme" || fail "theme is named Catppuccin Mocha in /theme" "$out"
out=$(check tokens 2>&1) && pass "every override is a documented color token" || fail "every override is a documented color token" "$out"
out=$(check colors 2>&1) && pass "every override color is lowercase #rrggbb" || fail "every override color is lowercase #rrggbb" "$out"
out=$(check palette 2>&1) && pass "theme uses the kitty Catppuccin Mocha colors" || fail "theme uses the kitty Catppuccin Mocha colors" "$out"

finish
