#!/usr/bin/env bash
# Run every tests/*.zsh in a clean environment. Exit non-zero on any failure.
set -u

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(dirname "$here")"
failed=0

command -v zsh >/dev/null 2>&1 || { echo "zsh not found" >&2; exit 2; }

for t in "$here"/*.zsh; do
  name="$(basename "$t")"
  [[ $name == _* ]] && continue
  echo "== $name"
  if env -i HOME="$HOME" PATH="/usr/bin:/bin:/usr/sbin:/sbin" TERM="${TERM:-dumb}" STARTUP_BUDGET="${STARTUP_BUDGET:-0.6}" \
       zsh -f "$t"; then
    echo "PASS $name"
  else
    echo "FAIL $name"
    failed=$((failed + 1))
  fi
done

if [[ -f "$repo/install.sh" ]]; then
  echo "== shellcheck"
  if command -v shellcheck >/dev/null 2>&1; then
    if shellcheck "$repo/install.sh" "$here/run.sh"; then
      echo "PASS shellcheck"
    else
      echo "FAIL shellcheck"; failed=$((failed + 1))
    fi
  else
    echo "SKIP shellcheck (not installed)"
  fi
fi

if ((failed > 0)); then
  echo "RESULT: $failed test script(s) failed"
  exit 1
fi
echo "RESULT: all tests passed"
