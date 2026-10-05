# Shared helpers for the zsh test scripts. Sourced, never run directly.
REPO="${${(%):-%x}:A:h:h}"
FAILURES=0

pass() { print -r -- "  PASS  $1"; }
fail() { print -r -- "  FAIL  $1${2:+: $2}"; FAILURES=$((FAILURES + 1)); }

# assert_true <description> <command...>
assert_true() {
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}

# require_files <path...>: abort the test script when a needed file is missing,
# so a missing module can never produce a vacuous pass.
require_files() {
  local f
  for f in "$@"; do
    [[ -f $f ]] || { fail "required file missing" "${f#$REPO/}"; finish; }
  done
}

finish() {
  if (( FAILURES > 0 )); then
    print -r -- "  ${FAILURES} failure(s)"
    exit 1
  fi
  exit 0
}
