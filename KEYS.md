# Keyboard cheat sheet

Every shortcut below comes from this repository (`kitty/kitty.conf`, `zsh/aliases.zsh`,
`zsh/functions.zsh`) or from the default bindings of the tools it installs. On macOS,
`Alt` is the Option key.

## Kitty

### Tabs

| Keys | Action |
|---|---|
| `Cmd+T` | New tab in the current directory |
| `Cmd+1` … `Cmd+9` | Jump to tab 1–9 |
| `Cmd+Shift+]` / `Cmd+Shift+[` | Next / previous tab (Kitty default) |
| `Cmd+W` | Close the current window or tab (Kitty default) |
| `Cmd+Alt+S` | Save the open tabs as a session file. Type `default.conf` at the prompt so they are restored at the next start |

### Splits

| Keys | Action |
|---|---|
| `Cmd+D` | Split vertically (new pane on the right, same directory) |
| `Cmd+Shift+D` | Split horizontally (new pane below, same directory) |
| `Cmd+Alt+←` / `→` / `↑` / `↓` | Focus the pane in that direction |
| `Cmd+]` / `Cmd+[` | Next / previous pane, cyclic (Kitty default) |
| `Cmd+Shift+Enter` | Toggle the `stack` layout: zoom the focused pane to full size, press again to restore the splits |
| Click | Focus a pane with the mouse |

### Git and Claude Code helpers

| Keys | Action |
|---|---|
| `Cmd+G` | Open **gitui** in a right-hand pane, in the current project |
| `Cmd+Shift+G` | New tab already split: shell on the left, gitui on the right |
| `Cmd+Shift+R` | **Review overlay**: gitui full screen on top of your work; `q` returns exactly where you were |
| `Cmd+Shift+C` | **Claude Code session picker** across all projects (see fzf keys below). `Enter` opens the session in a new tab in its project directory |
| `Cmd+Shift+E` | Copy a `@path#L42` reference: Kitty highlights every `path:line` on screen, press the shown letter, paste into the Claude Code prompt |

If gitui or the picker is not installed, the pane shows a hint and waits for a key instead of
vanishing (`bin/kitty-run`).

## fzf (inside the session picker)

| Keys | Action |
|---|---|
| Type | Filter live by project, branch or words from the first prompt |
| `↑` / `↓` (or `Ctrl+K` / `Ctrl+J`) | Move the cursor |
| `Enter` | Open the selected session |
| `Esc` or `Ctrl+C` | Close the picker without doing anything |

The preview pane shows the directory, the session id and the first three prompts.

## gitui (defaults)

| Keys | Action |
|---|---|
| `?` | Context help — the full list for the current screen |
| `1` … `5` | Tabs: Status, Log, Files, Stashing, Stashes |
| `Tab` / `Shift+Tab` | Move between the panels of a tab (e.g. unstaged ↔ staged ↔ diff) |
| `↑` / `↓` or `j` / `k` | Move; `PageUp` / `PageDown` scroll the diff |
| `Enter` | Stage / unstage the selected file (or hunk, in the diff) |
| `c` | Commit (type the message, `Enter` to confirm) |
| `d` | Discard the selected change (asks for confirmation) |
| `D` | Discard **all** unstaged changes (asks for confirmation) |
| `q` | Quit (closes the pane or overlay) |

gitui refreshes on its own when Claude Code writes files (`--watcher`).

## Claude Code

| Keys / command | Action |
|---|---|
| `/exit`, `Ctrl+D`, or `Ctrl+C` twice | Leave the session (it stays saved; resume it later with `cs` or `Cmd+Shift+C`) |
| `claude --resume <id>` | Resume a session by id (`cs` shows the ids) |
| `Shift+Enter` | New line in the prompt (Kitty passes it through natively) |

## Shell aliases and functions

| Command | Action |
|---|---|
| `gu` | `gitui --watcher` in the current directory |
| `cs` | Claude Code session picker (same as `Cmd+Shift+C`, in the current window) |
| `f5` | Reload the zsh configuration |
| `python` | `python3` |
| `rspec …` | `bundle exec rspec` with Datadog tracing disabled |
| `prdkube` / `stgkube` | Switch kubectl context to production / staging (needs `AWS_ACCOUNT_ID` in `zsh/local.zsh`) |
| `kpods` | `kubectl get pods` |
| `kstp <pod>` / `kstpsh <pod>` | Shell into the `stp` container (bash / sh) |
| `kbash <pod>` / `ksh <pod>` | Shell into the default container (bash / sh) |
| `klogs <pod>` / `kdp <pod>` / `kde <pod>` | Logs / delete / describe a pod |
| `kfallback <prefix>` | Shell into the first pod matching the prefix, trying `stp` bash → bash → sh |

## Prompt (Powerlevel10k)

| Command | Action |
|---|---|
| `p10k configure` | Interactive wizard; it writes to `zsh/p10k.zsh` in this repo |
| `p10k reload` | Reload the prompt configuration in the current shell |
