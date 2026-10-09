# Windows Terminal and WSL settings

Files for the Windows side of the WSL2 setup (see [docs/wsl2.md](../docs/wsl2.md), in Spanish).
Not tested on a real Windows host.

| File | What it does |
|------|--------------|
| `fragment.json` | Windows Terminal fragment: adds the "Catppuccin Mocha" color scheme (same colors as `kitty/theme.conf`) and updates the automatically generated "Ubuntu" profile to use it with the `MesloLGS NF` font, size 13 |
| `wslconfig.example` | Template for `%UserProfile%\.wslconfig`: mirrored networking, optional memory and CPU limits |

## Install the fragment

1. Install the MesloLGS NF fonts on Windows (download the four `.ttf` files from the
   powerlevel10k-media repository, select them in Explorer, "Install for all users").
2. In PowerShell, from the cloned repo (or copy the file by hand):

   ```powershell
   $dir = "$env:LOCALAPPDATA\Microsoft\Windows Terminal\Fragments\my_custom_terminal"
   New-Item -ItemType Directory -Force $dir
   Copy-Item \\wsl.localhost\Ubuntu\home\<USER>\src\my_custom_terminal\windows-terminal\fragment.json $dir
   ```

3. Restart Windows Terminal. The scheme appears under Settings > Appearance of the Ubuntu profile.

The fragment `updates` the profile by its GUID. The GUID in the file,
`{2c4de342-38b7-51cf-b940-2309a097f518}`, is the one Microsoft documents for the automatically
generated profile named exactly `Ubuntu`. For another distro name (for example `Ubuntu-24.04`),
compute its GUID with the Python snippet in Microsoft's fragment docs and replace it, or pick the
scheme and font by hand in Settings.

## What fragments cannot do

Fragments only carry `profiles` and `schemes`. Global settings such as `copyOnSelect` go in your own
`settings.json` (Settings > Open JSON file), at the top level:

```json
{
  "copyOnSelect": true
}
```

This mirrors `copy_on_select clipboard` in `kitty/kitty.conf`. Windows Terminal key bindings are not
managed here.

## Install `.wslconfig`

Copy `wslconfig.example` to `C:\Users\<USER>\.wslconfig`, then run `wsl --shutdown` in PowerShell.
