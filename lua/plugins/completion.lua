-- Autocompletion (blink.cmp) and snippets (LuaSnip + friendly-snippets).
-- Keys: <C-space> show, <CR> accept, <Tab>/<S-Tab> move in list and snippets.
return {
  {
    "L3MON4D3/LuaSnip",
    version = "v2.*",
    dependencies = { "rafamadriz/friendly-snippets" },
    config = function()
      require("luasnip.loaders.from_vscode").lazy_load()
    end,
  },
  {
    "saghen/blink.cmp",
    version = "1.*",
    event = "InsertEnter",
    dependencies = { "L3MON4D3/LuaSnip" },
    opts = {
      keymap = { preset = "default" },
      appearance = { nerd_font_variant = "mono" },
      completion = {
        menu = { border = require("core.settings").ui.border },
        documentation = {
          auto_show = true,
          auto_show_delay_ms = 200,
          window = { border = require("core.settings").ui.border },
        },
      },
      sources = {
        default = { "lsp", "path", "snippets", "buffer" },
      },
      snippets = { preset = "luasnip" },
    },
  },
}
