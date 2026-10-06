# bin/claude-sessions: list/resolve against fixture JSONL files only.
# Never reads the real ~/.claude.
source "${0:A:h}/_lib.zsh"

require_files "$REPO"/bin/{claude-sessions,kitty-run}
cs="$REPO/bin/claude-sessions"

for f in "$REPO"/bin/*(.N); do
  if out=$(zsh -n "$f" 2>&1); then pass "syntax ${f:t}"; else fail "syntax ${f:t}" "$out"; fi
done

tmp=$(mktemp -d "${TMPDIR:-/tmp}/claude-sessions.XXXXXX") || exit 1
tmp=${tmp:A}
trap 'rm -rf "$tmp"' EXIT
root="$tmp/cfg/projects"
mkdir -p "$root/-proj-alpha" "$root/-proj-beta" "$root/-proj-gamma" "$tmp/alpha" "$tmp/beta" "$tmp/gamma"

# 1: first user line is a caveat wrapper, the real prompt comes second.
{
  print -r -- '{"type":"summary","summary":"x"}'
  print -r -- '{"type":"user","sessionId":"sess-caveat","cwd":"'$tmp'/alpha","gitBranch":"main","timestamp":"2025-01-01T00:00:00Z","message":{"role":"user","content":"<local-command-caveat>ignore me</local-command-caveat>"}}'
  print -r -- '{"type":"user","sessionId":"sess-caveat","cwd":"'$tmp'/alpha","gitBranch":"main","timestamp":"2025-01-01T00:00:01Z","message":{"role":"user","content":"fix the login bug"}}'
  print -r -- '{"type":"user","sessionId":"sess-caveat","cwd":"'$tmp'/alpha","gitBranch":"main","message":{"role":"user","content":"second prompt"}}'
} > "$root/-proj-alpha/sess-caveat.jsonl"
# 2: array content with text blocks.
{
  print -r -- '{"type":"user","sessionId":"sess-array","cwd":"'$tmp'/beta","gitBranch":"feat/x","message":{"role":"user","content":[{"type":"text","text":"refactor the parser"}]}}'
} > "$root/-proj-beta/sess-array.jsonl"
# 3: cwd that does not exist.
{
  print -r -- '{"type":"user","sessionId":"sess-dead","cwd":"'$tmp'/gone","gitBranch":"dev","message":{"role":"user","content":"old work"}}'
} > "$root/-proj-beta/sess-dead.jsonl"

# 4: empty gitBranch on the first user record (fields must stay aligned).
nobranch=
{
  print -r -- '{"type":"user","sessionId":"sess-nobranch","cwd":"'$tmp'/gamma","gitBranch":"'$nobranch'","message":{"role":"user","content":"no branch prompt"}}'
} > "$root/-proj-gamma/sess-nobranch.jsonl"

stamp() { touch -t "$1$2$3$4$5" "$6"; }   # year month day hour minute file
stamp 2024 01 01 10 00 "$root/-proj-alpha/sess-caveat.jsonl"
stamp 2024 03 15 12 30 "$root/-proj-beta/sess-array.jsonl"
stamp 2024 02 02 09 00 "$root/-proj-beta/sess-dead.jsonl"
stamp 2023 12 01 08 15 "$root/-proj-gamma/sess-nobranch.jsonl"

run() { env -i HOME="$tmp/nohome" PATH="/usr/bin:/bin" CLAUDE_CONFIG_DIR="$tmp/cfg" zsh -f "$cs" "$@"; }

out=$(run --list 2>&1); rc=$?
(( rc == 0 )) && pass "--list exits 0" || fail "--list exits 0" "rc=$rc $out"
rows=(${(f)out})
(( ${#rows} == 4 )) && pass "--list prints four rows" || fail "--list prints four rows" "${#rows}: $out"

ids=(${(f)"$(print -rl -- $rows | awk -F'\t' '{print $2}')"})
[[ ${ids[*]} == "sess-array sess-dead sess-caveat sess-nobranch" ]] && pass "rows are ordered newest first by mtime" || fail "rows are ordered newest first by mtime" "${ids[*]}"

[[ $rows[1] == "2024-03-15 12:30  beta  feat/x  refactor the parser"* ]] && pass "array content row is formatted" || fail "array content row is formatted" "$rows[1]"
[[ $rows[3] == *"fix the login bug"* && $rows[3] != *"local-command-caveat"* ]] && pass "caveat wrapper line is skipped" || fail "caveat wrapper line is skipped" "$rows[3]"
[[ $rows[2] == *"[cwd missing]"* && $rows[1] != *"[cwd missing]"* && $rows[3] != *"[cwd missing]"* ]] && pass "only the dead-cwd row is marked" || fail "only the dead-cwd row is marked" "$rows[2]"

[[ $rows[4] == "2023-12-01 08:15  gamma  -  no branch prompt"$'\t'"sess-nobranch"$'\t'"$tmp/gamma" ]] && pass "empty gitBranch keeps columns aligned" || fail "empty gitBranch keeps columns aligned" "$rows[4]"
res=$(run --resolve sess-nobranch 2>&1)
[[ $res == "$tmp/gamma"$'\t'"sess-nobranch" ]] && pass "--resolve works with an empty branch" || fail "--resolve works with an empty branch" "$res"
prev=$(run --preview sess-nobranch 2>&1)
[[ $prev == *"branch:  -"* && $prev == *"no branch prompt"* ]] && pass "--preview keeps an empty branch aligned" || fail "--preview keeps an empty branch aligned" "$prev"

res=$(run --resolve sess-caveat 2>&1); rc=$?
[[ $res == "$tmp/alpha"$'\t'"sess-caveat" && $rc == 0 ]] && pass "--resolve prints cwd and id" || fail "--resolve prints cwd and id" "rc=$rc $res"
run --resolve nope >/dev/null 2>&1 && fail "--resolve fails for an unknown id" || pass "--resolve fails for an unknown id"

prev=$(run --preview sess-caveat 2>&1)
[[ $prev == *"$tmp/alpha"* && $prev == *sess-caveat* && $prev == *"fix the login bug"* && $prev == *"second prompt"* ]] && pass "--preview shows cwd, id and first prompts" || fail "--preview shows cwd, id and first prompts" "$prev"

# Cache: CLAUDE_SESSIONS_CACHE short-circuits the disk scan (preview/resolve reuse it).
cache="$tmp/cache.tsv"
print -r -- $'1700000000.0\tsess-cached\t'"$tmp/alpha"$'\tcb\tcached prompt' > "$cache"
out=$(env -i HOME="$tmp/nohome" PATH="/usr/bin:/bin" CLAUDE_CONFIG_DIR="$tmp/cfg" CLAUDE_SESSIONS_CACHE="$cache" zsh -f "$cs" --list 2>&1)
[[ $out == *"sess-cached"* && $out == *"cached prompt"* && $out != *sess-array* ]] && pass "--list reads CLAUDE_SESSIONS_CACHE instead of the disk" || fail "--list reads CLAUDE_SESSIONS_CACHE instead of the disk" "$out"
out=$(env -i HOME="$tmp/nohome" PATH="/usr/bin:/bin" CLAUDE_CONFIG_DIR="$tmp/cfg" CLAUDE_SESSIONS_CACHE="$cache" zsh -f "$cs" --preview sess-cached 2>&1)
[[ $out == *"cached prompt"* ]] && pass "--preview reads CLAUDE_SESSIONS_CACHE" || fail "--preview reads CLAUDE_SESSIONS_CACHE" "$out"
[[ -f $cache ]] && pass "a caller-provided cache is not deleted" || fail "a caller-provided cache is not deleted"

# The script's own temp cache is removed on exit.
mkdir -p "$tmp/tmpdir"
env -i HOME="$tmp/nohome" PATH="/usr/bin:/bin" TMPDIR="$tmp/tmpdir" CLAUDE_CONFIG_DIR="$tmp/cfg" zsh -f "$cs" --list >/dev/null 2>&1
left=("$tmp"/tmpdir/*(N))
(( ${#left} == 0 )) && pass "temp cache is removed on exit" || fail "temp cache is removed on exit" "${left[*]}"

# python3 guard: message, non-zero exit, and no key wait without a TTY.
mkdir -p "$tmp/nopy"
out=$(env -i HOME="$tmp/nohome" PATH="$tmp/nopy" CLAUDE_CONFIG_DIR="$tmp/cfg" ${commands[zsh]} -f "$cs" --list </dev/null 2>&1); rc=$?
[[ $out == *"python3 is required"* && $rc != 0 ]] && pass "missing python3 is reported (no wait without a TTY)" || fail "missing python3 is reported (no wait without a TTY)" "rc=$rc $out"

# Empty config dir: no rows, still exit 0.
mkdir -p "$tmp/empty/projects"
out=$(env -i HOME="$tmp/nohome" PATH="/usr/bin:/bin" CLAUDE_CONFIG_DIR="$tmp/empty" zsh -f "$cs" --list 2>&1); rc=$?
(( rc == 0 )) && [[ -z $out ]] && pass "empty config dir lists nothing" || fail "empty config dir lists nothing" "rc=$rc $out"

# kitty-run guard: missing command prints the hint and exits non-zero without waiting.
out=$(env -i HOME="$tmp/nohome" PATH="/usr/bin:/bin" zsh -f "$REPO/bin/kitty-run" definitely-not-a-tool-xyz </dev/null 2>&1); rc=$?
[[ $out == *"definitely-not-a-tool-xyz is not installed"*"./install.sh --with-tools"* && $rc != 0 ]] && pass "kitty-run explains a missing tool" || fail "kitty-run explains a missing tool" "rc=$rc $out"
out=$(env -i HOME="$tmp/nohome" PATH="/usr/bin:/bin" zsh -f "$REPO/bin/kitty-run" echo hello </dev/null 2>&1)
[[ $out == hello ]] && pass "kitty-run runs an installed command" || fail "kitty-run runs an installed command" "$out"
mkdir -p "$tmp/notgit" "$tmp/fakebin"
print -r -- '#!/bin/sh
echo gitui-ran' > "$tmp/fakebin/gitui"; chmod +x "$tmp/fakebin/gitui"
out=$(cd "$tmp/notgit" && env -i HOME="$tmp/nohome" PATH="$tmp/fakebin:/usr/bin:/bin" GIT_CEILING_DIRECTORIES="$tmp" zsh -f "$REPO/bin/kitty-run" gitui --watcher </dev/null 2>&1); rc=$?
[[ $out == *"not inside a git"* && $out != *gitui-ran* && $rc != 0 ]] && pass "kitty-run hints when gitui runs outside a git work tree" || fail "kitty-run hints when gitui runs outside a git work tree" "rc=$rc $out"

# mktemp failure must go through die (message, non-zero), not a bare exit.
out=$(TMPDIR=/nonexistent-dir-for-test env -i HOME="$tmp" PATH=/usr/bin:/bin TMPDIR=/nonexistent-dir-for-test CLAUDE_CONFIG_DIR="$tmp/cfg" zsh -f "$cs" --list 2>&1 </dev/null); rc=$?
if (( rc != 0 )) && [[ $out == *'could not create the cache file'* ]]; then pass "mktemp failure is reported through die"; else fail "mktemp failure is reported through die" "rc=$rc out=$out"; fi
# the dead cache path must not leak into the exec'd claude: the unset precedes exec.
if grep -q 'unset CLAUDE_SESSIONS_CACHE' "$cs" && [[ $(grep -n 'unset CLAUDE_SESSIONS_CACHE' "$cs" | cut -d: -f1) -lt $(grep -n 'exec claude --resume' "$cs" | cut -d: -f1) ]]; then pass "cache env var is unset before exec claude"; else fail "cache env var is unset before exec claude"; fi

finish
