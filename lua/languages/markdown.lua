-- Markdown: marksman (LSP: links, headings, references), prettier (format).
return {
  filetypes = { "markdown" },
  requires = { "node", "npm" }, -- for prettier
  options = { tabstop = 2, shiftwidth = 2, softtabstop = 2, expandtab = true },
  treesitter = { "markdown", "markdown_inline" },

  servers = {
    marksman = {},
  },

  formatters = { "prettier" },
  linters = {},
  format_on_save = false, -- prettier rewraps prose; format manually with <leader>lf

  tools = { "marksman", "prettier" },
}
