# 05 — Themes

Themes are registered in `lua/themes/` (one file per theme, like languages) and chosen in
`lua/user/settings.lua`. Shipped: **tokyonight**, **catppuccin**, **kanagawa**.

Only the active theme loads at startup. Others are installed but load the first time
they're used, so having many themes costs nothing.

## Switch theme

In `lua/user/settings.lua` (run `:UserConfig` to create it):

```lua
theme = { name = "catppuccin", variant = "latte" },
```

Any of these forms work wherever a theme is expected:

| Form | Example |
|---|---|
| theme name (default variant) | `"kanagawa"` |
| `<theme>-<variant>` | `"kanagawa-dragon"` |
| table | `{ name = "kanagawa", variant = "dragon" }` |
| any installed colorscheme | `"habamax"` (no variants or opts) |

| Theme | Variants (default first) |
|---|---|
| tokyonight | night, storm, moon, day |
| catppuccin | mocha, latte, frappe, macchiato |
| kanagawa | wave, dragon, lotus |

**Try themes without restarting:** `:Theme` (or `<leader>ut`) opens a picker. `:Theme kanagawa-dragon`
switches directly, with completion. This lasts for the session only. Put it in settings to keep it.

## Tweak a theme

Options go to the theme's `setup()`, merged over the defaults in `lua/themes/<name>.lua`:

```lua
theme = {
  name = "tokyonight",
  opts = {
    tokyonight = { transparent = true, styles = { sidebars = "transparent", floats = "transparent" } },
    catppuccin = { transparent_background = true },
  },
},
```

See `:help tokyonight`, `:help catppuccin`, `:help kanagawa` for every option.

## Per-language themes

Use a different theme while editing a language:

```lua
theme = {
  name = "tokyonight",
  per_language = {
    rust = "kanagawa-dragon",
    go = { name = "catppuccin", variant = "macchiato" },
  },
},
```

or put `theme = "..."` in that language's file (`lua/user/languages/rust.lua`).
`per_language` wins if both are set.

How it behaves:

- The theme follows the **focused** buffer. Entering a Rust file switches to kanagawa-dragon,
  and entering a file with no language theme switches back to the global theme.
- A Neovim colorscheme is **global**, so with a Rust and a Go file side by side, both windows
  show the theme of the one you're in. For differences that stay per window, use `highlights` (below).
- The explorer, pickers, terminals, and floating windows never trigger a switch.
- `:ThemeFollowToggle` (`<leader>uT`) turns switching on or off for the session.
  `theme.follow_language = false` turns it off permanently.
- A manual `:colorscheme x` becomes the new global theme for the session.

## Per-language highlights (per window)

`highlights` in a language file overrides highlight groups **only in windows showing that
language**. Other windows keep the normal colors, even side by side:

```lua
-- lua/user/languages/sql.lua
return {
  highlights = {
    Normal = { bg = "#1e1e2e" },
    CursorLine = { bg = "#2a2a3a" },
    ["@keyword"] = { fg = "#f38ba8", bold = true },
  },
}
```

Values are `nvim_set_hl` tables (`fg`, `bg`, `bold`, `italic`, `link`, ...). Groups not listed
fall back to the active theme. To derive colors from the current theme, use a function. It
runs again after every theme change:

```lua
highlights = function()
  local comment = vim.api.nvim_get_hl(0, { name = "Comment", link = false })
  return { ["@comment"] = { fg = comment.fg, italic = true, bold = true } }
end,
```

## Add a theme

Create `lua/user/themes/<name>.lua` (personal) or `lua/themes/<name>.lua` (shipped to everyone):

```lua
-- lua/user/themes/rose-pine.lua
return {
  plugin = "rose-pine/neovim",      -- GitHub owner/repo
  spec = { name = "rose-pine" },    -- extra lazy.nvim fields (optional)
  module = "rose-pine",             -- require(module).setup(opts); omit if no setup()
  colorscheme = "rose-pine",        -- variant "moon" -> :colorscheme rose-pine-moon
  variants = { "main", "moon", "dawn" },
  light_variants = { "dawn" },      -- sets 'background' to light for these
  default_variant = "main",
  opts = {},
}
```

Then set `theme = { name = "rose-pine" }`. Restart, and lazy.nvim installs it.

Quick alternative: add the plugin in `lua/user/plugins/` with `lazy = true` and set
`theme.name` to its colorscheme name. You lose variants, `opts`, and completion, but it works.

## Statusline and other plugins

Lualine uses `theme = "auto"` and follows the active colorscheme, including per-language switches.
Most themes also color bufferline, telescope, and neo-tree automatically.
