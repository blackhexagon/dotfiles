-- Twig (Symfony templates): tweaks on top of the LazyVim lang.twig extra.
-- twigcs v6.7.0 ships no twigcs.phar release asset, so Mason cannot install it.
-- twig-cs-fixer lints as well as formats, so it replaces twigcs for linting.
return {
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = vim.tbl_filter(function(name)
        return name ~= "twigcs"
      end, opts.ensure_installed or {})
    end,
  },
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = {
      linters_by_ft = {
        twig = { "twig-cs-fixer" },
      },
    },
  },
  -- twig-cs-fixer does not re-indent HTML, so Prettier with the Twig plugin
  -- handles the layout first. twig-cs-fixer runs last, so its coding standard
  -- always wins. Prettier comes from Mason; the plugin lives outside any project
  -- (nothing is added to the repo). Install or update it with:
  --   npm install --prefix ~/.local/share/prettier-twig @zackad/prettier-plugin-twig
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = function(_, opts)
      local plugin = vim.fn.expand("~/.local/share/prettier-twig/node_modules/@zackad/prettier-plugin-twig/src/index.js")

      opts.formatters_by_ft = opts.formatters_by_ft or {}
      opts.formatters_by_ft.twig = { "prettier-twig", "twig-cs-fixer" }

      opts.formatters = opts.formatters or {}
      opts.formatters["prettier-twig"] = {
        inherit = "prettier",
        -- Indentation comes from the project's .editorconfig.
        prepend_args = {
          "--plugin=" .. plugin,
          "--print-width=120",
          "--no-twig-always-break-objects", -- keep {slug: article.slug} on one line
        },
        condition = function()
          return vim.uv.fs_stat(plugin) ~= nil
        end,
      }
    end,
  },
}
