-- Latte (Nette templates). The filetype is "latte" (see filetype.lua) and
-- highlighting comes from the HTML treesitter parser.
--
-- Formatting: there is no Prettier plugin for Latte, so Prettier formats the file
-- as HTML and lua/latte.lua handles the Latte part (see the comment there).
-- Prettier comes from Mason and reads indentation from the project's .editorconfig.

-- "css" never changes rendered whitespace, but it sometimes produces awkward
-- breaks such as `<span\n>text</span\n>`. "ignore" avoids them, but it may add
-- or remove a space between inline elements, and it splits even short mixed
-- content like `<li>x <b>y</b> z</li>` onto separate lines.
local whitespace = "css"

-- Put every attribute on its own line when an element has more than one.
local single_attribute_per_line = true

return {
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = function(_, opts)
      opts.formatters_by_ft = opts.formatters_by_ft or {}
      opts.formatters_by_ft.latte = { "latte" }

      -- One formatter runs all three steps. Conform keeps going after a failed
      -- formatter and writes what the earlier ones produced, so separate steps
      -- could leave a half-formatted file. Here any failure leaves the buffer as is.
      opts.formatters = opts.formatters or {}
      opts.formatters.latte = {
        format = function(_, ctx, lines, callback)
          local latte = require("latte")
          local prettier = require("conform.formatters.prettier")
          local masked = latte.mask(lines)
          local cmd = {
            prettier.command(prettier, ctx), -- project node_modules first, then Mason
            "--stdin-filepath=" .. ctx.filename,
            "--parser=html",
            "--print-width=120",
            "--html-whitespace-sensitivity=" .. whitespace,
            single_attribute_per_line and "--single-attribute-per-line" or "--no-single-attribute-per-line",
          }
          local stdin = table.concat(masked, "\n") .. "\n"
          vim.system(cmd, { stdin = stdin, cwd = prettier.cwd(prettier, ctx) }, function(res)
            vim.schedule(function()
              if res.code ~= 0 then
                return callback("prettier: " .. vim.trim(res.stderr or ""))
              end
              local out = vim.split(res.stdout, "\n", { plain = true })
              if out[#out] == "" then
                out[#out] = nil
              end
              if latte.bracket_count(out) ~= latte.bracket_count(masked) then
                return callback(
                  "Prettier changed the HTML structure (a tag opened in an {if} branch?), file left as is"
                )
              end
              local bo = vim.bo[ctx.buf]
              local width = bo.shiftwidth > 0 and bo.shiftwidth or bo.tabstop
              callback(nil, latte.indent(out, bo.expandtab and string.rep(" ", width) or "\t"))
            end)
          end)
        end,
      }
    end,
  },
  -- Comment with {* *}: Latte still runs tags inside <!-- -->. Neovim asks for the
  -- commentstring of the treesitter language ("html"), so the override answers
  -- for html in latte buffers. Injected JS and CSS keep their own comments.
  {
    "folke/ts-comments.nvim",
    optional = true,
    config = function(_, opts)
      require("ts-comments").setup(opts)
      local get_option = vim.filetype.get_option
      ---@diagnostic disable-next-line: duplicate-set-field
      vim.filetype.get_option = function(filetype, option)
        if option == "commentstring" and vim.bo.filetype == "latte" and (filetype == "html" or filetype == "latte") then
          return "{* %s *}"
        end
        return get_option(filetype, option)
      end
    end,
  },
  {
    "windwp/nvim-ts-autotag",
    optional = true,
    opts = { aliases = { latte = "html" } },
  },
  {
    "neovim/nvim-lspconfig",
    optional = true,
    opts = {
      servers = {
        tailwindcss = {
          filetypes_include = { "latte" },
          settings = { tailwindCSS = { includeLanguages = { latte = "html" } } },
        },
      },
    },
  },
}
