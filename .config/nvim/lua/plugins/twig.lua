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
  -- Emmet abbreviations (div.card>ul>li*3) show up in the completion menu.
  {
    "neovim/nvim-lspconfig",
    optional = true,
    opts = {
      servers = {
        emmet_language_server = {
          filetypes = { "html", "twig" },
          init_options = { includeLanguages = { twig = "html" } },
        },
      },
    },
  },
  -- markuplint underlines HTML attributes that do not exist (hreff, fooo).
  -- Twig has no markuplint parser; the Nunjucks one reads the same {% %} {{ }} {# #}
  -- syntax. The rules live in markuplint-twig.json next to init.lua; Alpine and
  -- htmx attributes (x-, @, :, hx-) are allowed. Install or update it with:
  --   npm install --prefix ~/.local/share/markuplint markuplint @markuplint/nunjucks-parser
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = function(_, opts)
      local bin = vim.fn.expand("~/.local/share/markuplint/node_modules/.bin/markuplint")
      local config = vim.fn.stdpath("config") .. "/markuplint-twig.json"

      opts.linters_by_ft = opts.linters_by_ft or {}
      opts.linters_by_ft.twig = { "twig-cs-fixer", "markuplint-twig" }

      opts.linters = opts.linters or {}
      opts.linters["markuplint-twig"] = {
        cmd = bin,
        -- Reads the buffer from stdin, so it also checks unsaved changes.
        args = { "-", "--config", config, "--no-search-config", "--format", "JSON", "--no-color" },
        stdin = true,
        stream = "stdout",
        ignore_exitcode = true,
        condition = function()
          return vim.uv.fs_stat(bin) ~= nil
        end,
        parser = function(output)
          local ok, results = pcall(vim.json.decode, output, { luanil = { object = true, array = true } })
          if not ok or type(results) ~= "table" then
            return {}
          end
          local diagnostics = {}
          for _, r in ipairs(results) do
            if r.line and r.ruleId ~= "rule-deprecation" then
              local col = (r.col or 1) - 1
              local raw = r.raw or ""
              table.insert(diagnostics, {
                lnum = r.line - 1,
                col = col,
                -- Underline the whole attribute name, not just its first letter.
                end_col = (raw ~= "" and not raw:find("\n")) and col + #raw or nil,
                message = r.message,
                code = r.ruleId,
                severity = r.severity == "warning" and vim.diagnostic.severity.WARN or vim.diagnostic.severity.ERROR,
                source = "markuplint",
              })
            end
          end
          return diagnostics
        end,
      }
    end,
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
