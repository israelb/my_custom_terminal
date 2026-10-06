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
`Cmd+Shift+S`, enter `default.conf`. The saved file replaces
`sessions/default.conf` in this repo (review the diff before committing; it
contains your project paths).
