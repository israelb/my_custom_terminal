# README must cover the required topics, and every repo path it names must exist.
source "${0:A:h}/_lib.zsh"

require_files "$REPO/README.md"
readme="$REPO/README.md"

for heading in "Structure" "Quick start" "How PATH works" "Adding a tool" "Secrets" "iTerm2" "Rollback" "Tests"; do
  grep -Eq "^#{2,3} .*${heading}" "$readme" && pass "README section: $heading" || fail "README section: $heading"
done

# Backticked repo-relative paths (no globs/placeholders) must exist.
missing=()
for p in ${(u)${(f)"$(grep -oE '`(zsh|tests|iterm2|backup)/[A-Za-z0-9_.-]+`' "$readme" | tr -d '`')"}}; do
  [[ $p == zsh/local.zsh ]] && continue   # created by install.sh, git-ignored
  [[ -e $REPO/$p ]] || missing+=($p)
done
(( ${#missing} == 0 )) && pass "paths named in README exist" || fail "paths named in README exist" "${missing[*]}"

# Spanish help guides: both exist, both explain how to change widths, README and KEYS.md link them.
for g in gitui neovim; do
  require_files "$REPO/docs/$g.md"
  grep -Eq '^#{2,3} .*Ancho' "$REPO/docs/$g.md" && pass "docs/$g.md has an Ancho section" || fail "docs/$g.md has an Ancho section"
  grep -Fq "docs/$g.md" "$readme" && pass "README links docs/$g.md" || fail "README links docs/$g.md"
  grep -Fq "docs/$g.md" "$REPO/KEYS.md" && pass "KEYS.md links docs/$g.md" || fail "KEYS.md links docs/$g.md"
done
grep -Fq 'start_resizing_window' "$REPO/KEYS.md" && pass "KEYS.md documents start_resizing_window" || fail "KEYS.md documents start_resizing_window"

# macOS notation: the Spanish guides name the modifier as on the keyboard (Option ⌥), never "Alt"
# (kitty.conf keeps Kitty's own `alt` syntax). Words like "Alternativa" are not modifiers.
alt_hits=$(grep -nE '(^|[^A-Za-z])Alt\+|`Alt`' "$REPO/KEYS.md" "$REPO/docs/gitui.md" "$REPO/docs/neovim.md" 2>/dev/null)
[[ -z $alt_hits ]] && pass "guides write Option instead of Alt" || fail "guides write Option instead of Alt" "$alt_hits"
grep -q 'Option (⌥)' "$REPO/KEYS.md" && pass "KEYS.md explains the Option (⌥) key" || fail "KEYS.md explains the Option (⌥) key"

finish
