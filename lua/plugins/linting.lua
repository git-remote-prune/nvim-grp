-- Linting (nvim-lint). Linters come from lua/languages/<lang>.lua.
-- Runs on open, save, and leaving insert mode. Manual: <leader>ll
-- A language can skip a linter per buffer with `linter_conditions` (e.g. eslint
-- only when the project has an ESLint config).
return {
  {
    "mfussenegger/nvim-lint",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      local languages = require("languages")
      local lint = require("lint")

      lint.linters_by_ft = languages.linters_by_ft()
      local merge = require("core.util").merge
      for name, opts in pairs(languages.linter_overrides()) do
        local base = lint.linters[name]
        if type(base) == "function" then
          -- Some nvim-lint linters are functions returning the linter table
          lint.linters[name] = function()
            return merge(base(), opts)
          end
        else
          lint.linters[name] = merge(base, opts)
        end
      end

      local function run()
        local buf = vim.api.nvim_get_current_buf()
        if vim.bo[buf].buftype ~= "" then
          return
        end
        -- Skip linters that aren't installed (yet): nvim-lint would error on every run.
        -- Function-style linters are resolved by nvim-lint itself.
        local names = vim.tbl_filter(function(name)
          local linter = lint.linters[name]
          if linter == nil then
            require("core.util").notify_once(
              "lint:" .. name,
              ("nvim-lint has no linter %q (check `linters` in the language file)"):format(name),
              vim.log.levels.WARN
            )
            return false
          end
          local cmd = type(linter) == "table" and linter.cmd
          if type(cmd) == "function" then
            cmd = cmd()
          end
          return type(cmd) ~= "string" or vim.fn.executable(cmd) == 1
        end, languages.linters_for_buf(buf))
        if #names > 0 then
          lint.try_lint(names)
        end
      end

      vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave" }, {
        group = vim.api.nvim_create_augroup("UserLint", { clear = true }),
        callback = run,
      })

      vim.keymap.set("n", "<leader>ll", run, { desc = "Lint buffer" })
    end,
  },
}
