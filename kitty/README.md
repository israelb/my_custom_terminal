# Kitty

`kitty.conf` and `theme.conf` are linked to `~/.config/kitty` by `../install.sh`.

## Install

```sh
./install.sh --with-tools     # brew install --cask kitty, gitui, git-delta
```

Kitty lands in `/Applications/kitty.app`, the same location as the official
installer (https://sw.kovidgoyal.net/kitty/binary/). That page says to symlink
rather than copy the binaries, and gives no Homebrew-specific caveats. The cask
(`Casks/k/kitty.rb`) only declares command wrappers for `kitty` and `kitten`,
so this repo also appends `/Applications/kitty.app/Contents/MacOS` to PATH in
`zsh/path.zsh` (guarded: skipped when the directory is missing).

## Sessions

Kitty has no automatic save-on-quit. `startup_session sessions/default.conf`
loads a file at every start. To capture your project tabs: open them, press
`Cmd+Alt+S`, enter `default.conf`. The saved file replaces
`sessions/default.conf` in this repo (review the diff before committing; it
contains your project paths).

## Hotkeys added for overlays and Claude Code

| Key | Action |
|-----|--------|
| `Cmd+Shift+R` | `launch --type=overlay` running `kitty-run gitui --watcher` |
| `Cmd+Shift+C` | overlay running `kitty-run claude-sessions` |
| `Cmd+Shift+E` | `kitten hints --type=linenum --program=@ --linenum-action=self @{path}#L{line}` |
| `Cmd+F` | `launch --location=hsplit --allow-remote-control kitty +kitten kitty_search/search.py @active-kitty-window-id` (vendored, see `kitty_search/README.md`) |
| Global hotkey (System Settings) | `kitten quick-access-terminal`, configured in `quick-access-terminal.conf`; bind it under Keyboard Shortcuts → Services → General → "Quick access to kitty" |
| `Cmd+Alt+S` | `save_as_session` (moved from `Cmd+Shift+S`; kitty treats Option as `alt`) |

## Claude Code progress bar

`claude-progress.sh on|off` draws kitty's progress bar (OSC 9;4, kitty 0.47+,
option `progress_bar`) in indeterminate mode while Claude Code works. Claude
Code's own `terminalProgressBarEnabled` does not emit it in kitty. Wire it as
hooks in `~/.claude/settings.json`, reached through the `~/.config/kitty` link:

| Hook event | Command |
|------------|---------|
| `UserPromptSubmit` | `$HOME/.config/kitty/claude-progress.sh on` |
| `Stop`, `StopFailure`, `SessionEnd` | `$HOME/.config/kitty/claude-progress.sh off` |

Hooks have no controlling terminal (`/dev/tty` fails), so the script walks up
the process tree to the first ancestor with a TTY (the `claude` process) and
writes there. It does nothing outside kitty (`KITTY_WINDOW_ID` unset) or inside
tmux, which would need DCS passthrough. The bar stays on while Claude waits for
a permission or a question until the turn ends.

Decisions (sources: https://sw.kovidgoyal.net/kitty/launch/,
https://sw.kovidgoyal.net/kitty/kittens/hints/,
https://sw.kovidgoyal.net/kitty/remote-control/,
https://sw.kovidgoyal.net/kitty/conf/):

- **Helper scripts by bare name.** `launch` searches kitty's own PATH, then a
  default path list, then your login shell's PATH. The docs do not promise `~`
  expansion in launch arguments, so `kitty.conf` uses `kitty-run`, and
  `install.sh` symlinks `bin/kitty-run` and `bin/claude-sessions` into
  `~/.local/bin`, which `zsh/path.zsh` adds to PATH (guarded). `kitty-run`
  itself prepends `~/.local/bin` and Homebrew to PATH. It prints
  "`<cmd>` is not installed" and waits for a key when a tool is missing.
- **Remote control.** `allow_remote_control socket-only` accepts requests only
  over the socket and denies the TTY; `listen_on unix:/tmp/kitty-{kitty_pid}`
  gives one socket per instance (`KITTY_LISTEN_ON` is set in its windows, so
  `kitten @` finds it). Any local process of your user that can reach the socket
  can control kitty, so this is the narrowest setting that supports opening tabs.
  Both options need a kitty restart.
- **Reference copy.** The hints docs say `--program=@` copies the provided
  arguments when `--linenum-action=self`, with `{path}` and `{line}`
  placeholders, so no helper script is needed.
- **Not verified here:** Kitty is not installed on this machine, so the hotkeys,
  the overlay, the tab launch and the clipboard copy were not exercised.
