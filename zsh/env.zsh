# Environment variables. No secrets here: those go in local.zsh.

export ZSH="$HOME/.oh-my-zsh"
# EDITOR / VISUAL are exported in zshenv (read by every zsh, including the scripts
# Kitty launches), so gitui and git see the same editor everywhere.

# AWS profile for the credential rotation.
export AWS_PROFILE=rotacion-2026

# Compatibility with Ruby 2.7.
export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES

# Colors. BSD ls (macOS) only colors its output when CLICOLOR is set.
export CLICOLOR=1
# bat's "ansi" theme uses the terminal's 16 colors, so it follows kitty/theme.conf.
export BAT_THEME="ansi"
# fzf in Catppuccin Mocha (https://github.com/catppuccin/fzf), matching kitty/theme.conf.
# Only color names old fzf releases accept, so apt's fzf on Linux/WSL does not reject them.
export FZF_DEFAULT_OPTS="--color=bg+:#313244,spinner:#f5e0dc,hl:#f38ba8 \
--color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc \
--color=marker:#b4befe,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8,border:#6c7086"

# nvm home (the script itself is lazy-loaded in tools.zsh).
export NVM_DIR="$HOME/.nvm"

# graphify + ollama (local backend).
export OLLAMA_BASE_URL="http://localhost:11434"   # local Ollama endpoint
export OLLAMA_MODEL="qwen3:8b"                    # model used for extraction
export GRAPHIFY_OLLAMA_NUM_CTX=8192               # context window (the 2-4k default is too small for code)
export GRAPHIFY_OLLAMA_KEEP_ALIVE=30m             # keep the model loaded between calls
