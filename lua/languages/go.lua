-- Go: gopls, gofumpt + goimports (format), golangci-lint (lint), delve (debug).
-- Requires the Go toolchain on PATH (https://go.dev/dl).
return {
  filetypes = { "go", "gomod", "gowork" },
  requires = { "go" }, -- must be on PATH for Mason to install the tools
  options = { tabstop = 4, shiftwidth = 4, softtabstop = 4, expandtab = false },
  treesitter = { "go", "gomod", "gowork", "gosum" },

  servers = {
    gopls = {
      config = {
        -- Set explicitly: nvim-lspconfig's default also lists "gotmpl", which this Neovim doesn't know
        filetypes = { "go", "gomod", "gowork" },
        settings = {
          gopls = {
            gofumpt = true,
            staticcheck = true,
            usePlaceholders = true,
            analyses = { unusedparams = true, shadow = true },
            hints = { parameterNames = true, rangeVariableTypes = true },
          },
        },
      },
    },
  },

  formatters = { "goimports", "gofumpt" },
  linters = { "golangcilint" },
  -- golangci-lint exits with 7 while the code doesn't compile (gopls already reports
  -- that), which nvim-lint would show as an error on every save. Its JSON output is
  -- still valid, so ignore the exit code.
  linter_opts = { golangcilint = { ignore_exitcode = true } },
  -- golangci-lint type-checks the whole package and its imports: seconds on normal
  -- projects, minutes on huge ones (kubernetes). gopls already reports errors as you
  -- type, so run it only on save (and <leader>ll).
  lint_on = { "save" },
  -- golangci-lint only works inside a Go module, and nvim-lint's definition runs
  -- blocking shell calls on every lint, so skip it when it can't succeed.
  linter_conditions = {
    golangcilint = function(buf)
      return require("core.util").executable("golangci-lint") and vim.fs.root(buf, "go.mod") ~= nil
    end,
  },

  tools = { "gopls", "goimports", "gofumpt", "golangci-lint", "delve" },

  plugins = {
    -- Debug adapter for Go (uses delve). Loads only when a Go file is opened.
    {
      "leoluz/nvim-dap-go",
      ft = { "go", "gomod" },
      dependencies = { "mfussenegger/nvim-dap" },
      opts = function()
        -- Use Mason's dlv binary directly. On Windows, Mason's bin/dlv is a .cmd wrapper,
        -- and nvim-dap starts adapters without looking for .cmd files, so a bare "dlv"
        -- would run any older dlv.exe on PATH (e.g. from `go install` in ~/go/bin).
        -- That older delve may not support your Go version.
        local exe = require("core.util").is_windows and "dlv.exe" or "dlv"
        local mason_dlv = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", "delve", exe)
        return { delve = { path = vim.fn.executable(mason_dlv) == 1 and mason_dlv or "dlv" } }
      end,
    },
  },
}
