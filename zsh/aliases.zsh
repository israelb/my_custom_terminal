# Aliases. Kept after oh-my-zsh so they override its definitions.

alias python="python3"
alias f5='source ~/.zshrc'

# Colored listings with eza (icons need the MesloLGS NF font set in kitty.conf).
# Without eza, ls stays the system one, colored by CLICOLOR in env.zsh.
if (( $+commands[eza] )); then
  alias ls='eza --group-directories-first --icons=auto'
  alias ll='eza -lah --git --group-directories-first --icons=auto'
  alias lt='eza --tree --level=2 --group-directories-first --icons=auto'
fi

# Syntax-colored cat and man pages with bat (Debian/Ubuntu install it as batcat).
# --style=plain and --paging=never keep cat's output and behavior; the man pager
# line is the one bat's README gives (https://github.com/sharkdp/bat#man).
for _bat in bat batcat; do
  if (( $+commands[$_bat] )); then
    alias cat="$_bat --paging=never --style=plain"
    export MANPAGER="sh -c 'col -bx | $_bat -l man -p'"
    break
  fi
done
unset _bat

# `be` comes from the oh-my-zsh bundler plugin (bundle exec); do not redefine it.
_rspec_with_trace() {
  echo "Executing: DD_TRACE_ENABLED=false be rspec $*"
  DD_TRACE_ENABLED=false be rspec "$@"
}
alias rspec='_rspec_with_trace'

# Kubernetes contexts. AWS_ACCOUNT_ID is read from zsh/local.zsh at call time.
alias prdkube='kubectl config use-context arn:aws:eks:us-west-2:${AWS_ACCOUNT_ID:?set AWS_ACCOUNT_ID in zsh/local.zsh}:cluster/eks-production-v2'
alias stgkube='kubectl config use-context arn:aws:eks:us-west-2:${AWS_ACCOUNT_ID:?set AWS_ACCOUNT_ID in zsh/local.zsh}:cluster/eks-staging'
alias kpods='kubectl get pods'

# gitui with the notify-based file watcher (https://github.com/gitui-org/gitui, `gitui --help`).
alias gu='gitui --watcher'

# Claude Code session picker (bin/claude-sessions, linked into ~/.local/bin by install.sh).
alias cs='claude-sessions'
