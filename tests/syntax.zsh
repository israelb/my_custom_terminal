# Every file under zsh/ must parse with `zsh -n`.
source "${0:A:h}/_lib.zsh"

files=("$REPO"/zsh/*(.N))
(( ${#files} > 0 )) || fail "zsh/ contains files"

for f in $files; do
  if out=$(zsh -n "$f" 2>&1); then
    pass "syntax ${f:t}"
  else
    fail "syntax ${f:t}" "$out"
  fi
done

# The expected module set must exist.
for name in zshenv zprofile zshrc env.zsh path.zsh tools.zsh aliases.zsh functions.zsh local.zsh.example; do
  assert_true "file zsh/$name exists" test -f "$REPO/zsh/$name"
done

finish
