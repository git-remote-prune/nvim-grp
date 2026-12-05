-- Python: basedpyright (LSP), ruff (format + lint).
-- Requires Python on PATH (Mason installs these with pip).
return {
  filetypes = { "python" },
  requires = { "python3|python" }, -- must be on PATH for Mason to install the tools
  options = { tabstop = 4, shiftwidth = 4, softtabstop = 4, expandtab = true },
  treesitter = { "python" },

  servers = {
    basedpyright = {
      config = {
        settings = {
          basedpyright = { analysis = { typeCheckingMode = "standard" } },
        },
      },
    },
  },

  formatters = { "ruff_organize_imports", "ruff_format" },
  linters = { "ruff" },

  tools = { "basedpyright", "ruff" },
}
