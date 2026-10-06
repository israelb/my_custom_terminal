-- Treesitter parsers = syntax highlighting, indent and folds per language.
-- Pattern from the LazyVim starter's lua/plugins/example.lua (nvim-treesitter
-- `opts.ensure_installed`); LazyVim merges list options with its defaults and
-- with the parsers its language extras add, so this only adds to them.
-- https://github.com/LazyVim/starter/blob/main/lua/plugins/example.lua
-- Parsers are compiled on first start, which needs a C compiler and the
-- tree-sitter CLI (https://github.com/nvim-treesitter/nvim-treesitter, main branch).
return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = {
        "ruby",
        "bash",
        "lua",
        "vim",
        "vimdoc",
        "javascript",
        "typescript",
        "tsx",
        "python",
        "json",
        "yaml",
        "dockerfile",
        "markdown",
        "markdown_inline",
        "html",
        "css",
        "toml",
        "regex",
      },
    },
  },
}
