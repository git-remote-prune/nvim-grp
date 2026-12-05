-- Lua: lua_ls (LSP) and stylua (format). Needed to edit this config comfortably.
return {
  filetypes = { "lua" },
  requires = {}, -- must be on PATH for Mason to install the tools
  options = { tabstop = 2, shiftwidth = 2, softtabstop = 2, expandtab = true },
  treesitter = { "lua", "luadoc", "vim", "vimdoc", "query" },

  servers = {
    lua_ls = {
      config = {
        settings = {
          Lua = {
            diagnostics = { globals = { "vim" } },
            workspace = { checkThirdParty = false },
            telemetry = { enable = false },
          },
        },
      },
    },
  },

  formatters = { "stylua" },
  linters = {},

  tools = { "lua-language-server", "stylua" },
}
