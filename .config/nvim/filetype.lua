vim.filetype.add({
  extension = {
    latte = "latte",
  },
})

-- Latte has no treesitter parser, and its HTML part parses fine as HTML.
vim.treesitter.language.register("html", "latte")
