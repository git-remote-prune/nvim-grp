-- Override part of a shipped language. Lives at lua/user/languages/<name>.lua and is
-- merged over lua/languages/<name>.lua. Lists (formatters, linters, tools, ...) are
-- REPLACED, tables (options, servers, ...) are merged key by key.
return {
  -- Use biome instead of prettier + eslint_d
  formatters = { "biome" },
  linters = {},
  tools = { "typescript-language-server", "biome" },

  -- 4-space indent (other options keep their defaults)
  options = { tabstop = 4, shiftwidth = 4, softtabstop = 4 },

  -- Theme while editing TypeScript
  theme = "catppuccin-latte",

  -- Highlight tweaks only in windows showing TypeScript (other windows unchanged)
  -- highlights = { CursorLine = { bg = "#2a2a37" } },
}
