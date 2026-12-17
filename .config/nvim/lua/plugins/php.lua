-- PHP formatting: tweaks on top of the LazyVim lang.php extra (php_cs_fixer).
--
-- PHP CS Fixer refuses to run on a PHP version newer than it supports (mise
-- "latest" is often ahead of it) and conform then leaves the file unformatted.
-- - Projects with their own config: use it, and allow the newer PHP through
--   PHP_CS_FIXER_IGNORE_ENV (their config usually does not allow it).
-- - Other projects: use php-cs-fixer.php next to init.lua (@Symfony rules),
--   which allows the newer PHP with setUnsupportedPhpVersionAllowed.
local project_configs = { ".php-cs-fixer.php", ".php-cs-fixer.dist.php" }

local function has_project_config(ctx)
  return vim.fs.root(ctx.dirname, project_configs) ~= nil
end

return {
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = function(_, opts)
      local fallback = vim.fn.stdpath("config") .. "/php-cs-fixer.php"

      opts.formatters = opts.formatters or {}
      opts.formatters.php_cs_fixer = vim.tbl_extend("force", opts.formatters.php_cs_fixer or {}, {
        env = function(_, ctx)
          return has_project_config(ctx) and { PHP_CS_FIXER_IGNORE_ENV = "1" } or {}
        end,
        args = function(_, ctx)
          if has_project_config(ctx) then
            return { "fix", "$FILENAME" }
          end
          return { "fix", "--config=" .. fallback, "$FILENAME" }
        end,
      })
    end,
  },
}
