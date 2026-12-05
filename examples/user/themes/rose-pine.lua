-- Register a new theme so it gets variants, opts and :Theme completion.
-- Lives at lua/user/themes/<name>.lua. Then set theme.name = "rose-pine" in settings.
return {
  plugin = "rose-pine/neovim",
  spec = { name = "rose-pine" },
  module = "rose-pine",
  colorscheme = "rose-pine",
  variants = { "main", "moon", "dawn" },
  light_variants = { "dawn" },
  default_variant = "main",
  opts = {},
}
