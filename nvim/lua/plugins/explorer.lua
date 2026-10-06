-- Width of the file explorer sidebar (LazyVim's default explorer is snacks.nvim,
-- not neo-tree: nvim/lazy-lock.json has snacks.nvim and no neo-tree.nvim).
-- The explorer is a snacks picker; its source options live under
-- `opts.picker.sources.explorer` and its layout preset is `sidebar`
-- (width = 40, min_width = 40):
--   https://github.com/folke/snacks.nvim/blob/main/docs/explorer.md
--   https://github.com/folke/snacks.nvim/blob/main/docs/picker.md
-- Both numbers below are the defaults. To change the width, edit BOTH: `min_width`
-- is a floor, so a smaller `width` alone has no effect.
-- Neo-tree equivalent (only if the neo-tree extra is ever enabled): `window = { width = N }`.
return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          explorer = {
            layout = {
              layout = {
                width = 40,
                min_width = 40,
                -- position = "right", -- uncomment to dock the explorer on the right
              },
            },
          },
        },
      },
    },
  },
}
