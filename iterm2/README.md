# iTerm2

Two ways to carry the iTerm2 setup between machines. Neither touches your
current preferences until you opt in.

## Option A: load preferences from this repo (whole-app settings)

iTerm2 can keep **all** of its preferences in a folder and read/write them there.

1. Pick a folder inside your clone, for example `iterm2/prefs/` (create it).
2. iTerm2 > Settings > General > Preferences.
3. Tick **Load preferences from a custom folder or URL** and choose that folder.
   (The menu text is "Load preferences from a custom folder or URL".)
4. Set **Save changes** to *Automatically* (or *When quitting*) so edits land in the folder.
5. Restart iTerm2.

On a new machine, clone the repo, repeat steps 2-3 and iTerm2 loads the saved settings.

Caveat: the saved `com.googlecode.iterm2.plist` contains window state and
local paths. Review it before committing and keep it out of version control if
in doubt. This repo does not track one; `backup/iterm2.plist` is a one-off
snapshot taken before the restructure.

## Option B: import a single profile (`profile.json`)

`profile.json` is the default profile extracted from the snapshot, written in
iTerm2's *Dynamic Profiles* format. The name is `Dotfiles Default`.

```sh
mkdir -p "$HOME/Library/Application Support/iTerm2/DynamicProfiles"
cp iterm2/profile.json "$HOME/Library/Application Support/iTerm2/DynamicProfiles/dotfiles.json"
```

iTerm2 picks it up immediately: Profiles > `Dotfiles Default`. (Copy rather than
symlink if you want edits in iTerm2 not to flow back into the repo.)

What was removed from the extraction: `Working Directory` / `Custom Directory`
(machine-specific path), the original `Guid` and `Name`. Binary and date values
would have been dropped too, but the default profile had none.

Extraction used Python's `plistlib` on the xml1 plist (`plutil -convert xml1`)
because `plutil -convert json` fails on plists that contain binary data. It
worked here, but the iTerm2 profile schema changes between versions, so treat
`profile.json` as a starting point and re-export if something looks off.

## Re-exporting by hand

- One profile: Settings > Profiles > select it > **Other Actions...** > **Copy
  Profile as JSON**, then paste into a `{"Profiles": [ ... ]}` file.
- All settings: Option A, or copy
  `~/Library/Preferences/com.googlecode.iterm2.plist` and run
  `plutil -convert xml1` on the copy so it diffs cleanly.

## Fonts

The profile uses `MesloLGS-NF-Regular` 13 (the font Powerlevel10k expects); `./install.sh --with-tools` downloads the four MesloLGS NF faces into `~/Library/Fonts`.
