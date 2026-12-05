-- JSON / JSONC: jsonls (LSP: validation, schemas), prettier (format).
return {
  filetypes = { "json", "jsonc" },
  requires = { "node", "npm" },
  options = { tabstop = 2, shiftwidth = 2, softtabstop = 2, expandtab = true },
  treesitter = { "json" },

  servers = {
    jsonls = { bin = "vscode-json-language-server" },
  },

  formatters = { "prettier" },
  linters = {},

  tools = { "json-lsp", "prettier" },
}
