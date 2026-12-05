-- YAML: yaml-language-server (LSP, schema store for CI files, k8s, compose...), prettier (format).
return {
  filetypes = { "yaml" },
  requires = { "node", "npm" },
  options = { tabstop = 2, shiftwidth = 2, softtabstop = 2, expandtab = true },
  treesitter = { "yaml" },

  servers = {
    yamlls = {
      bin = "yaml-language-server",
      config = {
        settings = {
          yaml = { keyOrdering = false, schemaStore = { enable = true } },
        },
      },
    },
  },

  formatters = { "prettier" },
  linters = {},

  tools = { "yaml-language-server", "prettier" },
}
