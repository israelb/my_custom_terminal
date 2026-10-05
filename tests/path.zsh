# After loading the env/path layers, PATH has no duplicates and no dead dirs.
source "${0:A:h}/_lib.zsh"

require_files "$REPO"/zsh/{zshenv,zprofile,path.zsh}
source "$REPO/zsh/zshenv"
source "$REPO/zsh/zprofile"
source "$REPO/zsh/path.zsh"

dups=$(print -rl -- $path | sort | uniq -d)
if [[ -z $dups ]]; then pass "no duplicate PATH entries"; else fail "no duplicate PATH entries" "$dups"; fi

dead=()
for d in $path; do [[ -d $d ]] || dead+=("$d"); done
if (( ${#dead} == 0 )); then pass "every PATH entry exists"; else fail "every PATH entry exists" "${dead[*]}"; fi

for stale in "$HOME/Downloads/flutter/bin" "/opt/homebrew/opt/postgresql@15/bin"; do
  if (( ${path[(Ie)$stale]} )); then fail "stale entry removed" "$stale"; else pass "stale entry absent: ${stale/$HOME/~}"; fi
done

# The helper must be idempotent: calling it twice must not duplicate.
path_prepend_if_dir /usr/bin /usr/bin
count=${#${(M)path:#/usr/bin}}
if (( count == 1 )); then pass "path_prepend_if_dir is idempotent"; else fail "path_prepend_if_dir is idempotent" "count=$count"; fi

# Non-existent dirs are ignored.
before=${#path}
path_prepend_if_dir /nonexistent/dir/for/test
path_append_if_dir /nonexistent/dir/for/test
(( ${#path} == before )) && pass "missing dirs are skipped" || fail "missing dirs are skipped"

finish
