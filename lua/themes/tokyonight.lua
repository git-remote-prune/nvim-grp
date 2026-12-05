-- Tokyo Night. Variants: night, storm, moon, day. Options: :help tokyonight
return {
  plugin = "folke/tokyonight.nvim",
  module = "tokyonight", -- require(module).setup(opts)
  colorscheme = "tokyonight", -- variant "storm" -> :colorscheme tokyonight-storm
  variants = { "night", "storm", "moon", "day" },
  light_variants = { "day" },
  default_variant = "night",
  opts = {},
}
