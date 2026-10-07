-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- Git: switch branch (e.g. back to main after checking out a commit from the git log).
-- LazyVim ships Snacks.picker.git_branches (confirm = git_checkout) but maps no key to it;
-- <leader>gc is free in core (only the fzf/telescope extras use it, not enabled here).
vim.keymap.set("n", "<leader>gc", function()
  Snacks.picker.git_branches()
end, { desc = "Git Branches (checkout)" })
