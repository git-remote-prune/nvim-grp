-- Bash / sh: bash-language-server (LSP, runs shellcheck for diagnostics), shfmt (format).
return {
  filetypes = { "sh", "bash" },
  requires = { "node", "npm" }, -- bash-language-server is an npm package
  options = { tabstop = 2, shiftwidth = 2, softtabstop = 2, expandtab = true },
  treesitter = { "bash" },

  servers = {
    bashls = {},
  },

  formatters = { "shfmt" },
  linters = {},

  tools = { "bash-language-server", "shellcheck", "shfmt" },
}
