-- A brand-new language: any file in lua/user/languages/ without a built-in
-- counterpart is added as a new language and is active. `filetypes` is required.
-- (Python, C/C++, Bash, JSON, YAML and Markdown are already built in: enable them
-- with languages.extra in settings.lua instead.)
return {
  filetypes = { "ruby" },
  requires = { "ruby", "gem" }, -- Mason installs these tools with gem
  options = { tabstop = 2, shiftwidth = 2, softtabstop = 2, expandtab = true },
  treesitter = { "ruby" },
  servers = { ruby_lsp = {} },
  formatters = { "rubocop" },
  linters = {},
  tools = { "ruby-lsp", "rubocop" },
}
