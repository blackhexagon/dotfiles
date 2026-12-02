return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        -- Top-level `hidden`/`ignored` get overridden by each source's own
        -- defaults (e.g. sources.files sets hidden = false), so set per source.
        sources = {
          files = {
            hidden = true, -- show dotfiles in <leader>ff
          },
        },
      },
    },
  },
}
