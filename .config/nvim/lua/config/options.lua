-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- Enable spell checking
vim.opt.spell = true
vim.opt.spelllang = "en_us"
vim.opt.spelloptions = "camel" -- Don't flag camelCase/PascalCase as spelling errors

-- Load project-local .nvim.lua (asks for :trust on first use / after changes)
vim.o.exrc = true
