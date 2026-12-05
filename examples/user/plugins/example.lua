-- Extra plugins and overrides. Every file in lua/user/plugins/ is imported by lazy.nvim
-- AFTER the shipped plugins; a spec with the same plugin name is merged into the
-- shipped one, so you can change it without editing lua/plugins/.
return {
  -- Add a plugin
  -- { "folke/todo-comments.nvim", event = "VeryLazy", opts = {} },

  -- Change options of a shipped plugin (opts are deep-merged)
  -- { "nvim-neo-tree/neo-tree.nvim", opts = { window = { width = 30 } } },

  -- Turn a shipped plugin off
  -- { "akinsho/bufferline.nvim", enabled = false },

  -- Add a colorscheme that isn't in lua/themes/, then set theme.name = "gruvbox"
  -- { "ellisonleao/gruvbox.nvim", lazy = true },
}
