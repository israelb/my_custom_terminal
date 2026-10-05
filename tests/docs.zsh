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

finish
