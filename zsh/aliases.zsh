# Aliases. Kept after oh-my-zsh so they override its definitions.

alias python="python3"
alias f5='source ~/.zshrc'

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
