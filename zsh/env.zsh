# Environment variables. No secrets here: those go in local.zsh.

export ZSH="$HOME/.oh-my-zsh"
# EDITOR / VISUAL are exported in zshenv (read by every zsh, including the scripts
# Kitty launches), so gitui and git see the same editor everywhere.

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
