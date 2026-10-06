# No credential or account identifier may live in any tracked or trackable file.
source "${0:A:h}/_lib.zsh"

cd "$REPO" || exit 1

# Shape patterns only: this file holds no secret value, not even a fragment.
patterns=(
  'arn:aws:[a-z0-9-]*:[a-z0-9-]*:[0-9]{12}:'              # ARN with a literal account id
  '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[a-z]{2,}'            # email address
  '[0-9a-f-]{36}\.mock\.pstmn\.io'                        # Postman mock host
  'AKIA[0-9A-Z]{16}'                                        # AWS access key id
  '\bsk-[A-Za-z0-9]{20,}'                                  # API secret key
  'ghp_[A-Za-z0-9]{36}'                                     # GitHub token
  'AIza[0-9A-Za-z_-]{35}'                                   # Google API key
  '(PASSWORD|SECRET|TOKEN|API_KEY)=["'"'"']?[^"'"'"'<$ ]{4,}'  # secret var set to a non-placeholder
)
regex="${(j:|:)patterns}"

# Files git tracks or would track (ignored files such as local.zsh excluded).
if git rev-parse --git-dir >/dev/null 2>&1; then
  files=("${(@f)$(git ls-files -co --exclude-standard)}")
else
  files=("${(@f)$(find . -type f -not -path './.git/*')}")
fi

hits=$(grep -nE -- "$regex" $files 2>/dev/null)
if [[ -z $hits ]]; then pass "no known secret patterns in ${#files} files"; else fail "secret patterns found" "$hits"; fi

# Bare 12-digit numbers (account ids). The lookaround excludes floats (plist colours) and
# hex digests (git commit hashes in nvim/lazy-lock.json) by refusing hex/dot neighbours.
ids=$(grep -nE -- '(^|[^0-9a-fA-F.])[0-9]{12}([^0-9a-fA-F.]|$)' $files 2>/dev/null)
if [[ -z $ids ]]; then pass "no 12-digit account ids"; else fail "12-digit ids found" "$ids"; fi

# local.zsh must be ignored; the example must only contain placeholders.
if git rev-parse --git-dir >/dev/null 2>&1; then
  assert_true "zsh/local.zsh is git-ignored" git check-ignore -q zsh/local.zsh
fi
example=zsh/local.zsh.example
for key in AWS_ACCOUNT_ID GEMINI_API_KEY YODA_POSTMAN_HOST; do
  line=$(grep -E "^#? ?(export )?${key}=" "$example" | head -1)
  if [[ -z $line ]]; then
    fail "$example documents $key"
  elif [[ $line == *'="<'[A-Z_]'>"'* || $line == *'="<'[A-Z_]*'>"'* ]]; then
    pass "$example: $key is a <PLACEHOLDER>"
  else
    fail "$example: $key is a <PLACEHOLDER>" "$line"
  fi
done


# Self-guard: tests must never hide values by gluing adjacent quoted literals together.
dq=$'\x22'; sq=$'\x27'
glue="${dq}[^${dq}]*${dq}${dq}[^${dq}]*${dq}|${sq}[^${sq}]*${sq}${sq}[^${sq}]*${sq}"
glued=$(git ls-files -- tests 2>/dev/null | xargs grep -nE -- "$glue" 2>/dev/null)
if [[ -z $glued ]]; then pass "no adjacent quoted-literal concatenation in tests/"; else fail "adjacent quoted literals in tests/" "$glued"; fi

finish
