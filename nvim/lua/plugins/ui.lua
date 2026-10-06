-- Catppuccin Mocha, to match kitty/theme.conf.
-- catppuccin/nvim ships with LazyVim; the colorscheme is set the documented way
-- (a LazyVim opts override, as in the starter's example.lua for gruvbox):
-- https://github.com/LazyVim/starter/blob/main/lua/plugins/example.lua
return {
  { "catppuccin/nvim", name = "catppuccin", opts = { flavour = "mocha" } },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "catppuccin-mocha",
    },
  },
}
