# Interactive startup time of the new config, with the old ~/.zshrc as baseline.
source "${0:A:h}/_lib.zsh"
zmodload zsh/datetime

BUDGET=${STARTUP_BUDGET:-0.6}
RUNS=3

tmp=$(mktemp -d "${TMPDIR:-/tmp}/zsh-startup.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

# zsh reads $ZDOTDIR/.zshrc, so expose the repo files under dotted names.
mkdir -p "$tmp/new" "$tmp/old" "$tmp/cache"
ln -s "$REPO/zsh/zshenv"   "$tmp/new/.zshenv"
ln -s "$REPO/zsh/zprofile" "$tmp/new/.zprofile"
ln -s "$REPO/zsh/zshrc"    "$tmp/new/.zshrc"
[[ -r $HOME/.zshrc ]] && ln -s "$HOME/.zshrc" "$tmp/old/.zshrc"

require_files "$REPO"/zsh/{zshenv,zprofile,zshrc}

fmt() { local x out=(); for x in "$@"; do out+=("$(printf '%.3f' $x)"); done; print -r -- "${(j:, :)out}"; }

# time_runs <zdotdir> -> prints sorted runtimes, one per line
time_runs() {
  local zd="$1" i t0 t1 out=()
  # Warm-up run populates compdump/caches and is discarded.
  env ZDOTDIR="$zd" XDG_CACHE_HOME="$tmp/cache" HISTFILE="$tmp/hist" zsh -i -c exit >/dev/null 2>&1
  for i in {1..$RUNS}; do
    t0=$EPOCHREALTIME
    env ZDOTDIR="$zd" XDG_CACHE_HOME="$tmp/cache" HISTFILE="$tmp/hist" zsh -i -c exit >/dev/null 2>&1
    t1=$EPOCHREALTIME
    out+=($(( t1 - t0 )))
  done
  print -rl -- ${(n)out}
}

new=("${(@f)$(time_runs "$tmp/new")}")
median=${new[2]}
print -r -- "  new config runs (s): $(fmt $new)  median=$(fmt $median)  budget=$BUDGET"

# Guard against a vacuous pass: the config must really have loaded.
# Either the robbyrussell fallback (no p10k on this host) or an empty ZSH_THEME with
# the p10k function loaded (p10k installed): both prove the config ran. Anything else fails.
theme=$(env ZDOTDIR="$tmp/new" XDG_CACHE_HOME="$tmp/cache" HISTFILE="$tmp/hist" zsh -i -c 'if (( $+functions[p10k] )); then print -r -- "p10k"; else print -r -- "$ZSH_THEME"; fi' 2>/dev/null | tail -1)
loaded=$(env ZDOTDIR="$tmp/new" XDG_CACHE_HOME="$tmp/cache" HISTFILE="$tmp/hist" zsh -i -c 'alias be >/dev/null && alias gst >/dev/null && (( $+functions[nvm] )) && print ok' 2>/dev/null | tail -1)
[[ $loaded == ok ]] && pass "oh-my-zsh plugins and lazy nvm are active" || fail "oh-my-zsh plugins and lazy nvm are active"
[[ $theme == robbyrussell || $theme == p10k ]] && pass "config loads (theme=$theme)" || fail "config loads" "theme='$theme'"

if [[ -e $tmp/old/.zshrc ]]; then
  old=("${(@f)$(time_runs "$tmp/old")}")
  print -r -- "  baseline ~/.zshrc runs (s): $(fmt $old)  median=$(fmt ${old[2]})"
fi

if (( median < BUDGET )); then pass "startup median < ${BUDGET}s"; else fail "startup median < ${BUDGET}s" "$(printf '%.3f' $median)s"; fi

finish
