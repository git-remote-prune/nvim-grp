-- Your personal settings. Lives at lua/user/settings.lua (gitignored), so pulling
-- updates of this config never conflicts with it.
-- Set only what you want to change; everything else keeps its default
-- (see lua/core/settings.lua for every key). Restart Neovim after editing.
return {
  -- leader = " ",

  theme = {
    name = "tokyonight", -- tokyonight | catppuccin | kanagawa | any colorscheme
    -- variant = "storm",  -- tokyonight: night storm moon day
    --                     -- catppuccin: latte frappe macchiato mocha
    --                     -- kanagawa:   wave dragon lotus

    -- Options passed to a theme's setup():
    -- opts = { tokyonight = { transparent = true } },

    -- A different theme while editing a language:
    -- per_language = {
    --   rust = "kanagawa-dragon",
    --   go = { name = "catppuccin", variant = "macchiato" },
    -- },
    -- follow_language = true,
  },

  -- ui = { border = "single", icons = false },

  -- Any vim.opt option:
  -- options = { relativenumber = false, wrap = true, clipboard = "" },

  -- format_on_save = false,

  -- Languages (built-ins: csharp go java lua rust sql typescript zig are on by default;
  -- python cpp bash json yaml markdown are available). :LangStatus lists them.
  -- languages = {
  --   extra = { "python", "yaml" },   -- turn on available ones
  --   disabled = { "java", "csharp" }, -- turn off defaults
  --   -- enabled = { "go", "lua" },    -- or pick exactly your set ("all" = everything)
  -- },

  -- When language tools (LSP servers, formatters...) are installed by Mason:
  -- "on_use" (first file of that language, default) | "startup" | false (:LangInstall)
  -- tools = { auto_install = "on_use" },

  -- treesitter = { auto_install = true }, -- needs the tree-sitter CLI + a C compiler
}
