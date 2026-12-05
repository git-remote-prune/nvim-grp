-- Catppuccin. Variants: latte (light), frappe, macchiato, mocha. Options: :help catppuccin
return {
  plugin = "catppuccin/nvim",
  spec = { name = "catppuccin" }, -- extra lazy.nvim spec fields
  module = "catppuccin",
  colorscheme = "catppuccin",
  variants = { "latte", "frappe", "macchiato", "mocha" },
  light_variants = { "latte" },
  default_variant = "mocha",
  opts = {},
}
