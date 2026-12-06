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
      -- Language overrides (linter_opts) are applied lazily: a linter's module is only
      -- loaded when it first runs. Some run blocking commands while loading (nvim-lint's
      -- golangcilint runs `go env` and `golangci-lint version`), which would otherwise
      -- freeze the first file open of every session.
      local merge = require("core.util").merge
      for name, opts in pairs(languages.linter_overrides()) do
        local base, merged -- module loaded once; a table linter is merged once
        lint.linters[name] = function()
          if base == nil then
            local ok, mod = pcall(require, "lint.linters." .. name)
            base = ok and mod or {}
          end
          if type(base) == "function" then -- builds its settings per run
            return merge(base(), opts)
          end
          merged = merged or merge(base, opts)
          return merged
        end
      end

      -- ev: the autocmd event table, or nil for a manual run (<leader>ll, always lints)
      local function run(ev)
        local buf = vim.api.nvim_get_current_buf()
        if vim.bo[buf].buftype ~= "" then
          return
        end
        -- The language's `lint_on` decides which events lint (doc 04)
        if type(ev) == "table" and ev.event then
          local lang = languages.for_filetype(vim.bo[buf].filetype)
          local when = lang and lang.lint_on or { "open", "save", "insert_leave" }
          local key = ({ BufReadPost = "open", BufWritePost = "save", InsertLeave = "insert_leave" })[ev.event]
          if not vim.list_contains(when, key) then
            return
          end
        end
        -- Skip linters that aren't installed (yet): nvim-lint would error on every run.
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
          if type(linter) == "function" then -- lazily loaded or function-style linter
            local ok, resolved = pcall(linter)
            linter = ok and resolved or {}
          end
          local cmd = type(linter) == "table" and linter.cmd
          if type(cmd) == "function" then
            cmd = cmd()
          end
          return type(cmd) ~= "string" or require("core.util").executable(cmd)
        end, languages.linters_for_buf(buf))
        if #names > 0 then
          lint.try_lint(names)
        end
      end

      vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "InsertLeave" }, {
        group = vim.api.nvim_create_augroup("UserLint", { clear = true }),
        callback = run,
      })

      vim.keymap.set("n", "<leader>ll", function()
        run()
      end, { desc = "Lint buffer" })
    end,
  },
}
