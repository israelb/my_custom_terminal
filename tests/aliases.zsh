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

# EDITOR must point at a runnable editor. It is exported from zsh/zshenv because programs
# launched by Kitty (kitty-run -> gitui -> `e`) never read env.zsh; gitui execs it without
# a shell, so an absolute path is required. The minimal PATH mimics that launch environment.
ed=$(env -i HOME="$HOME" PATH=/usr/bin:/bin zsh -f -c 'source "'"$REPO"'/zsh/zshenv"; print -r -- $EDITOR' 2>/dev/null)
if [[ -n $ed && -x ${ed%% *} ]]; then pass "zshenv exports a runnable absolute EDITOR ($ed)"; else fail "zshenv exports a runnable absolute EDITOR" "EDITOR='$ed'"; fi
if [[ -x /usr/local/bin/code || -x /opt/homebrew/bin/code || -x /usr/bin/code ]]; then
  # --wait keeps git and gitui blocked until the file's tab is closed in VS Code.
  if [[ $ed == */code\ --wait ]]; then pass "EDITOR prefers VS Code (code --wait) when installed"; else fail "EDITOR prefers VS Code (code --wait) when installed" "EDITOR='$ed'"; fi
elif [[ -x /opt/homebrew/bin/nvim || -x /usr/local/bin/nvim ]]; then
  if [[ $ed == */nvim ]]; then pass "EDITOR falls back to nvim without VS Code"; else fail "EDITOR falls back to nvim without VS Code" "EDITOR='$ed'"; fi
fi
vis=$(env -i HOME="$HOME" PATH=/usr/bin:/bin zsh -f -c 'source "'"$REPO"'/zsh/zshenv"; print -r -- $VISUAL' 2>/dev/null)
if [[ $vis == "$ed" ]]; then pass "VISUAL mirrors EDITOR"; else fail "VISUAL mirrors EDITOR" "VISUAL='$vis'"; fi

finish
