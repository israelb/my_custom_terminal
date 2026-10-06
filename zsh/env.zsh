# Environment variables. No secrets here: those go in local.zsh.

export ZSH="$HOME/.oh-my-zsh"
# Editor for git, gitui's `e` key and anything else that honors $EDITOR.
# Prefer Neovim; fall back to vim so the variable always points at a real command.
if command -v nvim >/dev/null 2>&1; then export EDITOR=nvim; else export EDITOR=vim; fi
export VISUAL="$EDITOR"

# AWS profile for the credential rotation.
export AWS_PROFILE=rotacion-2026

# Compatibility with Ruby 2.7.
export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES

# nvm home (the script itself is lazy-loaded in tools.zsh).
export NVM_DIR="$HOME/.nvm"

# graphify + ollama (local backend).
export OLLAMA_BASE_URL="http://localhost:11434"   # local Ollama endpoint
export OLLAMA_MODEL="qwen3:8b"                    # model used for extraction
export GRAPHIFY_OLLAMA_NUM_CTX=8192               # context window (the 2-4k default is too small for code)
export GRAPHIFY_OLLAMA_KEEP_ALIVE=30m             # keep the model loaded between calls
