-- Settings: the single table every part of the config reads its choices from.
--
--   defaults (this file)  <-  lua/user/settings.lua  (deep-merged, lists replaced)
--
-- The defaults below ARE the opinions of this config. Maintainers change them here;
-- users override them in lua/user/settings.lua (run :UserConfig). See docs/11.
local util = require("core.util")

local defaults = {
  leader = " ",
  localleader = "\\",

  theme = {
    -- Theme file name in lua/themes/ ("tokyonight", "catppuccin", "kanagawa"),
    -- a "<theme>-<variant>" colorscheme name ("catppuccin-latte"),
    -- or any installed colorscheme ("habamax").
    name = "tokyonight",
    -- variant = "storm", -- optional; omitted = the theme's default_variant
    -- Per-theme overrides passed to the theme's setup(), e.g. { tokyonight = { transparent = true } }
    opts = {},
    -- Switch theme when entering a buffer of a language: { rust = "kanagawa-dragon", go = "catppuccin" }.
    -- Note: a colorscheme is global, so all windows show the theme of the focused buffer.
    per_language = {},
    -- false = ignore per_language and per-language `theme` fields
    follow_language = true,
  },

  ui = {
    border = "rounded", -- "none", "single", "double", "rounded", "solid", "shadow"
    icons = true, -- false if your terminal font is not a Nerd Font
  },

  -- Any vim.opt option. Applied after the built-in options in lua/config/options.lua.
  options = {},

  -- Global default for format-on-save (toggle at runtime with :FormatToggle).
  format_on_save = true,

  languages = {
    -- THE built-in languages that are on by default. Every file in lua/languages/ is
    -- available; only these are active. "all" = every built-in language.
    -- Users: replace this list, or use `extra` / `disabled` to adjust it.
    enabled = { "csharp", "go", "java", "lua", "rust", "sql", "typescript", "zig" },
    -- Built-in languages to turn on in addition to `enabled`, e.g. { "python" }
    extra = {},
    -- Languages to turn off, e.g. { "java", "csharp" }
    disabled = {},
  },

  tools = {
    -- When Mason installs a language's tools (LSP servers, formatters, linters, debuggers):
    --   "on_use"  = the first time you open a file of that language (default)
    --   "startup" = every enabled language's tools at startup
    --   false     = never; install yourself with :LangInstall or :Mason
    auto_install = "on_use",
  },

  treesitter = {
    -- Install the parsers of enabled languages automatically (needs the
    -- tree-sitter CLI and a C compiler, see :checkhealth core).
    auto_install = true,
  },
}

-- Tables whose keys are free-form (not checked for typos)
local freeform = {
  ["options"] = true,
  ["theme.opts"] = true,
  ["theme.per_language"] = true,
}
-- Keys allowed even though they have no default value, with their accepted types
local optional = {
  ["theme.variant"] = { "string" },
}
-- Keys that accept a type other than their default's
local alt_types = {
  ["languages.enabled"] = { "string" }, -- "all"
  ["tools.auto_install"] = { "boolean" },
}

-- Problems found in the user settings (unknown keys, wrong types). Reported at
-- startup and by :checkhealth core.
local problems = {}

local function check(def, user, path)
  for key, value in pairs(user) do
    local p = path == "" and tostring(key) or (path .. "." .. tostring(key))
    local d = def[key]
    if d == nil then
      if optional[p] then
        if not vim.tbl_contains(optional[p], type(value)) then
          table.insert(problems, ("%s: expected %s, got %s"):format(p, table.concat(optional[p], "|"), type(value)))
        end
      else
        table.insert(problems, ("unknown setting %q (typo?)"):format(p))
      end
    elseif type(d) ~= type(value) and not vim.tbl_contains(alt_types[p] or {}, type(value)) then
      table.insert(problems, ("%s: expected %s, got %s"):format(p, type(d), type(value)))
    elseif type(value) == "table" and not util.is_list(d) and not util.is_list(value) and not freeform[p] then
      check(d, value, p)
    end
  end
end

local user = util.user_require("settings") or {}
if type(user) ~= "table" then
  table.insert(problems, "lua/user/settings.lua must return a table")
  user = {}
end
check(defaults, user, "")

local settings = util.merge(defaults, user)

if #problems > 0 then
  util.notify_once(
    "settings",
    "lua/user/settings.lua:\n  " .. table.concat(problems, "\n  ") .. "\nSee :checkhealth core",
    vim.log.levels.WARN
  )
end

-- Not part of the settings themselves; read by core.health
setmetatable(settings, {
  __index = {
    _problems = problems,
    _defaults = defaults,
  },
})

return settings
