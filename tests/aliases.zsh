# Aliases and functions that must survive the restructure.
source "${0:A:h}/_lib.zsh"

require_files "$REPO"/zsh/{aliases.zsh,functions.zsh}
source "$REPO/zsh/aliases.zsh"
source "$REPO/zsh/functions.zsh"

for a in python f5 rspec prdkube stgkube kpods gu; do
  assert_true "alias $a" alias $a
done
for fn in kstp kstpsh kbash ksh klogs kdp kde kfallback _rspec_with_trace; do
  assert_true "function $fn" whence -w $fn
done

# Account id must come from the environment, never from the repo.
for a in prdkube stgkube; do
  body=${aliases[$a]}
  [[ $body == *AWS_ACCOUNT_ID* ]] && pass "$a reads AWS_ACCOUNT_ID" || fail "$a reads AWS_ACCOUNT_ID" "$body"
done
[[ ${aliases[python]} == python3 ]] && pass "python -> python3" || fail "python -> python3"

# The omz bundler alias `be` must not be shadowed by this repo.
if grep -Eq '^\s*(alias be=|function be\b|be\(\))' "$REPO"/zsh/*.zsh; then fail "be is not redefined"; else pass "be is not redefined"; fi

# EDITOR must point at an installed command (gitui's `e` key and git use it).
ed=$(zsh -f -c 'source "'"$REPO"'/zsh/env.zsh"; print -r -- $EDITOR' 2>/dev/null)
[[ -n $ed ]] && command -v "${ed%% *}" >/dev/null 2>&1 && pass "EDITOR resolves to an installed command ($ed)" || fail "EDITOR resolves to an installed command" "EDITOR='$ed'"
if command -v nvim >/dev/null 2>&1; then
  [[ $ed == nvim ]] && pass "EDITOR prefers nvim when installed" || fail "EDITOR prefers nvim when installed" "EDITOR='$ed'"
fi

finish
