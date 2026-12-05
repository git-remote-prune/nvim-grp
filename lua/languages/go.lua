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
  linters = { "golangci_lint" },
  -- golangci-lint only works inside a Go module, and nvim-lint's definition runs
  -- blocking shell calls on every lint, so skip it when it can't succeed.
  linter_conditions = {
    golangci_lint = function(buf)
      return vim.fn.executable("golangci-lint") == 1 and vim.fs.root(buf, "go.mod") ~= nil
    end,
  },

  tools = { "gopls", "goimports", "gofumpt", "golangci-lint", "delve" },

  plugins = {
    -- Debug adapter for Go (uses delve). Loads only when a Go file is opened.
    {
      "leoluz/nvim-dap-go",
      ft = { "go", "gomod" },
      dependencies = { "mfussenegger/nvim-dap" },
      opts = {},
    },
  },
}
