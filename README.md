# my_custom_terminal

Portable, fast zsh setup (oh-my-zsh, Powerlevel10k prompt) plus iTerm2
instructions. Clone anywhere, run one script, get the same shell.

Startup: about 0.13 s on the author's machine, down from about 1.1 s for the
original single-file `.zshrc` (see [Tests](#tests) to measure yours).

See [KEYS.md](KEYS.md) for the keyboard cheat sheet (Kitty, gitui, fzf, Claude Code, aliases) — written in Spanish at the owner's request.
See [docs/gitui.md](docs/gitui.md) for the gitui guide (tabs, review flow, why its panes cannot be resized) — in Spanish.
See [docs/neovim.md](docs/neovim.md) for the Neovim/LazyVim guide (keys, panel and explorer width) — in Spanish.
See [docs/wsl2.md](docs/wsl2.md) for Windows with WSL2 (Godot, Unity, Blender, git strategy, `.wslconfig`) — in Spanish.

## Structure

```
zsh/
  zshenv            ~/.zshenv   every zsh: cargo env, flutter path (minimal)
  zprofile          ~/.zprofile login shells: brew shellenv, docker bin
  zshrc             ~/.zshrc    thin loader: sources the modules below in order
  env.zsh           exports (EDITOR, AWS_PROFILE, ollama/graphify, ...)
  path.zsh          PATH helpers and guarded entries
  tools.zsh         oh-my-zsh + plugins, p10k loading, lazy nvm, rbenv, uv, ngrok
  p10k.zsh          Powerlevel10k prompt configuration
  aliases.zsh       python, f5, rspec wrapper, kube aliases
  functions.zsh     kstp/kbash/ksh/klogs/kdp/kde/kfallback
  wsl.zsh           WSL2 only: open/clip, git.exe on Windows drives, godot/blender/unity launchers
  local.zsh.example template for secrets and machine-specific values
kitty/              Kitty config, theme, startup session (linked to ~/.config/kitty)
git/gitconfig       delta pager settings, included from ~/.gitconfig
nvim/               Neovim config: LazyVim starter plus extras (linked to ~/.config/nvim)
claude/themes/      Claude Code color themes (linked file by file into ~/.claude/themes)
claude/mods/        Claude Code mods, loaded through CLAUDE_CODE_PLUGIN_DIRS (set in zshenv)
docs/               Spanish help guides for gitui, Neovim/LazyVim and Windows (WSL2)
windows-terminal/   Windows Terminal fragment (Catppuccin Mocha) and .wslconfig example
iterm2/             how to move iTerm2 settings + a default profile as JSON
backup/             masked snapshots of the ORIGINAL config (see backup/MASKED.md)
tests/              zsh test scripts and tests/run.sh
install.sh          idempotent installer (macOS, WSL2 and Linux)
```

Load order in `zshrc`: `env`, `path`, `tools`, `aliases`, `functions`, then
`local.zsh` if present (so it can override anything).

## Quick start

Prerequisites: zsh, git, [oh-my-zsh](https://ohmyz.sh) in `~/.oh-my-zsh` with
the custom plugins `zsh-autosuggestions`, `zsh-syntax-highlighting` and
`zsh-autocomplete` in `~/.oh-my-zsh/custom/plugins/`.

```sh
git clone <this repo> ~/src/my_custom_terminal
cd ~/src/my_custom_terminal
./install.sh --dry-run        # preview, changes nothing
./install.sh                  # on a terminal: menu to pick components, mode and tools
./install.sh --only zsh,nvim  # link only these components (zsh kitty gitui nvim git bin claude)
./install.sh --with-tools     # optional: brew install fzf zoxide eza bat powerlevel10k gitui git-delta neovim
                              # fd ripgrep tree-sitter-cli, the kitty cask and MesloLGS NF fonts,
                              # then a headless Neovim plugin sync
exec zsh
```

Components: `zsh` (`~/.zshenv`, `~/.zprofile`, `~/.zshrc`, `zsh/local.zsh`),
`kitty`, `gitui` and `nvim` (their `~/.config` folders), `git` (the delta include
in `~/.gitconfig`), `bin` (`kitty-run` and `claude-sessions` in `~/.local/bin`)
and `claude` (the Claude Code themes in `~/.claude/themes`; other themes there are kept).
`--only` works with `--dry-run` and `--uninstall`. Without a terminal (pipes,
CI, agents) `./install.sh` never prompts and links every component; `--menu`
forces the menu.

Claude Code theme: `claude/themes/catppuccin-mocha.json` uses the same Catppuccin Mocha
colors as `kitty/theme.conf`. After installing, pick **Catppuccin Mocha** in Claude Code
with `/theme`. The format and color tokens are documented in
[Create a custom theme](https://code.claude.com/docs/en/terminal-config.md);
`tests/claude.zsh` rejects unknown tokens, which Claude Code would ignore silently.

Claude Code mods: each folder in `claude/mods/` is a mod (TypeScript hooks that change
how Claude Code behaves). `zsh/zshenv` (read by every zsh, including the non-interactive ones kitty launches) adds every one of them to
`CLAUDE_CODE_PLUGIN_DIRS`, so every `claude` started from a new shell loads them, and an
edit reloads at the end of the turn. `blast-radius` (a pinned copy of Anthropic's sample, with a
fix and tests, see its README) holds risky Bash commands (`rm -r`/`-f`, `git reset --hard`,
`git clean`, force push, migrations), shows what they would change, and runs them only after
you press Proceed. Check a mod with
`claude plugin validate claude/mods/<mod>` and `claude plugin test claude/mods/<mod>`.

Third-party Claude Code plugins: `./install.sh --with-tools` (with the `claude` component)
installs the ones listed in `CLAUDE_PLUGINS` in `install.sh`, each pinned to the commit whose
source was read before adding it, through `claude plugin marketplace add <owner/repo#commit>`:
[filetree](https://github.com/data-goblin/claude-code-filetree) (a file tree pane; installed with
`work=off`, so it never moves the session to another repo on its own) and
[image-view](https://github.com/jarrodwatts/claude-image-view) (thumbnails of pasted images
above the prompt, drawn with kitty's graphics protocol). A plugin already installed is left as
it is, and without `claude` on PATH the step is skipped. To move one to a newer commit, read
that commit's source first, then change its line.

`install.sh` is idempotent. Existing files that are not already our symlinks
are moved to `~/.dotfiles-backup-<timestamp>/` first. The repo can live
anywhere: `zshrc` resolves its own real path through the symlink.

`--with-tools` installs the packages and fonts. Powerlevel10k is wired up by
the config (see [Prompt (Powerlevel10k)](#prompt-powerlevel10k)); nothing in the
config activates fzf's key bindings or zoxide yet, so add their `eval`/`init` lines to
`zsh/tools.zsh` when you want them. eza and bat are used when installed: `ls`,
`ll` and `lt` run eza with icons, `cat` and `man` are colored by bat, and fzf uses
the Catppuccin Mocha colors of the Kitty theme (`zsh/aliases.zsh`, `zsh/env.zsh`).

### For AI agents

To install this setup on a machine, clone the repo, run `./install.sh --dry-run`
first and review its output, then run `./install.sh` (add `--with-tools` only if
the user wants packages and fonts installed). Ask the user which components they
want and pass them with `--only`, for example `./install.sh --only zsh,nvim`;
never use `--menu`, it waits for keyboard input. Do not edit the user's dotfiles by
hand: the installer symlinks the repo files, backs up existing ones to
`~/.dotfiles-backup-<timestamp>/`, and is safe to re-run. Put secrets and
machine-specific values in `zsh/local.zsh`, never in tracked files. Verify with
`tests/run.sh`, then ask the user to run `exec zsh`.

The aliases in `zsh/aliases.zsh` are the author's own (`python`, `rspec` with
Datadog tracing off, the `prdkube`/`stgkube` EKS contexts, `gu`, `cs`) and
may not fit the user. Ask which aliases they want to keep or drop. Add the
user's own aliases and functions to `zsh/local.zsh` (git-ignored, loaded last,
so it overrides anything), not to `zsh/aliases.zsh`.

## Windows (WSL2)

Supported through WSL2 (Ubuntu) with zsh and Windows Terminal; Godot, Unity and
Blender stay Windows apps. Not tested on a real Windows host: the behavior is
covered by tests with fake `WSL_DISTRO_NAME`, `OSTYPE` and `PATH`.

1. Enable WSL2 and install Ubuntu: `wsl --install -d Ubuntu` (PowerShell, admin).
2. Clone inside WSL, never under `/mnt`: `git clone <this repo> ~/src/my_custom_terminal`.
3. Run `./install.sh --with-tools` (apt, asks for `sudo`).
4. Install the MesloLGS NF fonts on Windows (WSL cannot provide them).
5. Copy `windows-terminal/fragment.json` to
   `%LOCALAPPDATA%\Microsoft\Windows Terminal\Fragments\my_custom_terminal\`
   and `windows-terminal/wslconfig.example` to `%UserProfile%\.wslconfig`
   (see `windows-terminal/README.md`).
6. Set `GODOT_EXE`, `BLENDER_EXE` and `UNITY_EXE` in `zsh/local.zsh`
   (template: `zsh/local.zsh.example`) to use the `godot`, `blender` and `unity` launchers.

`install.sh` picks the OS itself (`darwin`, `wsl`, `linux`); force it with
`DOTFILES_OS=darwin|wsl|linux`. On WSL it skips the kitty link, Homebrew and the
fonts, uses apt for the tools, and only prints a note for what apt lacks
(`eza`, `gitui`, `git-delta`, `tree-sitter-cli`). macOS behavior is unchanged.

Git: repos on `/mnt/c` or `/mnt/d` use Git for Windows through the `git` function in
`zsh/wsl.zsh`; repos inside WSL use WSL git. Details, engine examples, mirrored
networking and troubleshooting: [docs/wsl2.md](docs/wsl2.md) (Spanish).

## Prompt (Powerlevel10k)

- **Install**: `./install.sh --with-tools` runs `brew install powerlevel10k` and
  downloads the four MesloLGS NF fonts into `~/Library/Fonts` when missing.
- **Fallback**: `zsh/tools.zsh` loads the theme from
  `$HOMEBREW_PREFIX/share/powerlevel10k/powerlevel10k.zsh-theme` only if that
  file exists; otherwise oh-my-zsh keeps the `robbyrussell` theme, so a machine
  without p10k still works.
- **Config**: `zsh/p10k.zsh` (lean style, two lines, Nerd Font icons). Running
  `p10k configure` writes to this repo file, because `POWERLEVEL9K_CONFIG_FILE`
  points here. Review the diff before committing.
- **Instant prompt**: the block at the top of `zsh/zshrc` must stay first; set
  to `quiet` so init output such as the nvm notice does not trigger warnings.
- **Font**: set the terminal font to `MesloLGS NF`. The iTerm2 profile in
  `iterm2/profile.json` already does (`MesloLGS-NF-Regular` 13).
- **Context-aware segments**: node, rbenv and pyenv versions show only in a
  matching project (or when they differ from the global version); `kubecontext`
  shows only while typing kubectl, helm, k9s and similar commands; `aws` only for
  aws, terraform and pulumi.

## Second terminal: Kitty

Kitty runs next to iTerm2 for two things iTerm2 does not do well here: restoring
your project tabs after a restart, and one key for a gitui split. Config:
`kitty/kitty.conf` (linked to `~/.config/kitty`), Catppuccin Mocha colors in
`kitty/theme.conf`. Install notes and PATH: `kitty/README.md`.

| Key | Action |
|-----|--------|
| `Cmd+G` | split right in the current directory running `gitui --watcher` |
| `Cmd+Shift+G` | new tab in the current directory, already split: shell left, gitui right |
| `Cmd+T` | new tab in the current directory |
| `Cmd+D` / `Cmd+Shift+D` | vertical / horizontal split (Cmd+Shift+D replaces kitty's close_window default) |
| `Cmd+Option+arrows` | move between splits |
| `Cmd+Shift+Enter` | zoom the active split (stack layout), again to restore |
| `Cmd+1` .. `Cmd+9` | go to tab N |
| `Cmd+Shift+R` | review overlay: `gitui --watcher` over the current window |
| `Cmd+Shift+C` | Claude Code session picker (fzf) in an overlay |
| `Cmd+Shift+E` | pick a `file:line` on screen and copy `@path#Lline` |
| `Cmd+Option+S` | save the current tabs and splits as a session file |

- **Restore tabs**: kitty has no automatic save-on-quit. `startup_session`
  loads `kitty/sessions/default.conf` at every start. Open your project tabs,
  press `Cmd+Option+S`, enter `default.conf`; the file is written into the repo
  (it holds your project paths, so review it before committing).
  See https://sw.kovidgoyal.net/kitty/sessions/.
- **Claude Code session picker**: `Cmd+Shift+C` (or `cs` in a shell) lists the
  sessions under `${CLAUDE_CONFIG_DIR:-~/.claude}/projects` newest first
  (date, project, branch, first prompt) with fzf; the preview shows the cwd,
  session id and first three prompts. Enter opens a new Kitty tab in the
  session's directory running `claude --resume <id>`; without Kitty remote
  control it resumes in the current window. A session whose directory is gone
  is marked `[cwd missing]`. Needs `fzf` (`--with-tools`) and `python3`.
  `install.sh` links `bin/kitty-run` and `bin/claude-sessions` into
  `~/.local/bin`; `kitty-run` shows a hint instead of a vanishing window when
  a tool is missing. Adapted from ideas in DenoBY/familiar, not a copy.
- **Copy a reference**: `Cmd+Shift+E` highlights every `path:line` match on
  screen; press its hint letter and `@path#Lline` (for example
  `@src/app.rb#L42`) lands on the clipboard, ready to paste into Claude Code.
- **gitui**: `gu` in any shell runs `gitui --watcher`; config lives in
  `~/.config/gitui/` and needs nothing from this repo.
- **delta**: `git/gitconfig` sets delta as the git pager (line numbers,
  `n`/`N` navigation, `zdiff3` conflicts). `install.sh` never replaces
  `~/.gitconfig` (it holds your identity); it adds one `include.path` entry,
  once, and `--uninstall` removes exactly that entry.

### gitui theme

`gitui/theme.ron` is linked to `~/.config/gitui/theme.ron` by `install.sh`. It only overrides the
command bar and selection colors so they stay readable on the Catppuccin palette; everything else
is gitui's default.

## Editor (Neovim + LazyVim)

[LazyVim](https://www.lazyvim.org/installation) is a ready-made Neovim setup
(plugin manager, LSP, search, file explorer, Treesitter highlighting). `nvim/`
is the LazyVim starter vendored into this repo (no submodule), so the editor
config is versioned and portable like the rest.

- **Install**: `./install.sh` links `nvim/` to `~/.config/nvim` (an existing
  directory is backed up first). `./install.sh --with-tools` also installs
  `neovim`, `fd`, `ripgrep` and `tree-sitter-cli` with brew, then runs
  `nvim --headless "+Lazy! sync" +qa` (see https://lazy.folke.io/usage) so the
  first interactive `nvim` starts instantly. The sync needs network access and
  is skipped when `nvim` is missing or `~/.config/nvim` is not linked here.
- **First start**: run `nvim`, then `:LazyHealth` to check everything loaded.
  Treesitter compiles parsers with a C compiler and the `tree-sitter` CLI (the
  `nvim-treesitter` main branch requires it); `tree-sitter-cli` comes from
  `--with-tools`.
- **Extras**: language support is enabled in `nvim/lazyvim.json`
  (ruby, typescript, python, json, yaml, docker, markdown). `:LazyExtras` opens
  the extras browser and rewrites that file, so commit the change.
- **Treesitter parsers**: `nvim/lua/plugins/treesitter.lua` adds ruby, bash, lua,
  vim, vimdoc, javascript, typescript, tsx, python, json, yaml, dockerfile,
  markdown, markdown_inline, html, css, toml and regex on top of LazyVim's defaults.
- **Update plugins**: `:Lazy sync` inside Neovim. `nvim/lazy-lock.json`, written by
  lazy.nvim, pins the versions; commit it to make other machines reproducible.
- **Add a plugin or override one**: drop a spec file in `nvim/lua/plugins/*.lua`
  (see the commented examples at
  https://github.com/LazyVim/starter/blob/main/lua/plugins/example.lua).
  `nvim/lua/plugins/ui.lua` sets the Catppuccin Mocha colorscheme to match Kitty.
- **Git**: LazyVim's lazygit keymap is left as is and does nothing without
  lazygit; this repo uses gitui (`gu`, `Cmd+G`).
- **Rollback**: `./install.sh --uninstall` removes the link and restores the
  previous `~/.config/nvim` if there was one. Plugin data in `~/.local/share/nvim`
  can be deleted by hand.

## How PATH works

- `typeset -U path PATH` (in `zshenv` and `path.zsh`) removes duplicates for good.
- `path_prepend_if_dir` and `path_append_if_dir` (defined in `zsh/path.zsh`) add a
  directory only if it exists, and never twice. Missing directories are
  silently skipped, so one file works on any machine.
- Later `path_prepend_if_dir` arguments win: the last one ends up first.
- Removed on purpose: `~/Downloads/flutter/bin` and `postgresql@15` (dead paths).

## Adding a tool

1. A new directory on PATH: add it to the list in `zsh/path.zsh`, for example
   `path_prepend_if_dir "$HOME/.local/share/mytool/bin"`.
2. A new integration (completion, `eval "$(tool init zsh)"`): add it to
   `zsh/tools.zsh`, guarded with `command -v tool >/dev/null 2>&1`.
   If it costs more than about 50 ms, make it lazy like `nvm` there.
3. Run `bash tests/run.sh`.

Notes on the speed choices:

- **nvm** is lazy: the default node version's `bin` directory is on PATH
  directly, so `node`, `npm`, `npx` and global npm binaries work at once; the
  `nvm` function loads the real nvm on first call.
- **rbenv** stays eager, with `--no-rehash` and a background `rbenv rehash`.
  Lazy stubs were unnecessary at this startup time and an eager rbenv keeps
  `ruby`, `bundle`, `rspec` and the oh-my-zsh `be` alias working exactly as before.

## Secrets

Nothing sensitive is committed. Put machine-specific values in `zsh/local.zsh`
(git-ignored, created by `install.sh` from `zsh/local.zsh.example`):

```sh
export AWS_ACCOUNT_ID="..."      # used by prdkube / stgkube
export GEMINI_API_KEY="..."
export YODA_POSTMAN_HOST="..."
```

`prdkube` and `stgkube` fail with a clear message if `AWS_ACCOUNT_ID` is unset.
`tests/secrets.zsh` scans the repo for known secret patterns on every run.
The originals in `backup/` have their secret values replaced by placeholders;
`backup/MASKED.md` lists each one.

## nvm

Both layouts work: Homebrew (`$HOMEBREW_PREFIX/opt/nvm`) and the upstream
installer (`$NVM_DIR/nvm.sh`). Homebrew is recommended on macOS (`brew install
nvm`): `brew upgrade` keeps it current, and it is the layout the installer and
tests assume. With the upstream layout, interactive shells print a one-line
notice to explain this.

## iTerm2

See `iterm2/README.md`: load preferences from a custom folder, or import
`iterm2/profile.json` as a Dynamic Profile. `backup/iterm2.plist` is a
snapshot of the previous settings (xml1).

## Rollback

```sh
./install.sh --uninstall
```

removes our symlinks and restores the newest backup of each file from
`~/.dotfiles-backup-*`. By hand: `rm ~/.zshrc && mv ~/.dotfiles-backup-<ts>/.zshrc ~/`.
`backup/zshrc` is a masked copy of the original, for reference only (its secret
values are gone).

## Tests

```sh
bash tests/run.sh      # all of the below, each in a clean `env -i` shell
shellcheck install.sh
```

| Script | Checks |
|--------|--------|
| `tests/syntax.zsh` | `zsh -n` on every file in `zsh/` |
| `tests/path.zsh` | no duplicate or dead PATH entries; helper behavior |
| `tests/aliases.zsh` | aliases and functions exist; `be` is not shadowed |
| `tests/secrets.zsh` | no secret patterns in tracked files |
| `tests/startup.zsh` | median of 3 interactive startups below 0.6 s (prints baseline too) |
| `tests/install.zsh` | installer in a throwaway HOME: dry-run, idempotency, backup, uninstall |
| `tests/install_only.zsh` | `--only` installs and uninstalls just the chosen components; bad names exit 2 |
| `tests/install_menu.zsh` | interactive menu driven through stdin: toggles, modes, tools, cancel, TTY detection |
| `tests/iterm2.zsh` | `iterm2/profile.json` is valid, path-free, uses the MesloLGS font |
| `tests/prompt.zsh` | p10k loads when installed, robbyrussell fallback, instant prompt first |
| `tests/kitty.zsh` | kitty config: font, splits layout, gitui/overlay/session/reference hotkeys, theme |
| `tests/claude_sessions.zsh` | `bin/claude-sessions` list/resolve/preview on fixtures; `kitty-run` guard |
| `tests/git.zsh` | gitconfig keys; include added once and removed on uninstall; kitty and nvim links |
| `tests/nvim.zsh` | `nvim/` Lua files compile (skipped without nvim); extras in `lazyvim.json`; Treesitter parsers |
| `tests/windows.zsh` | Windows Terminal fragment is valid and matches `kitty/theme.conf`; `.wslconfig` example; WSL2 docs |
| `tests/docs.zsh` | this README has the required sections and real paths |

`STARTUP_BUDGET=0.9 bash tests/run.sh` loosens the startup budget on a slow machine.
