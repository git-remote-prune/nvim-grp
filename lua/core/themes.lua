-- Theme registry and switcher.
--
--   lua/themes/<name>.lua       shipped theme definitions (one file per theme)
--   lua/user/themes/<name>.lua  user themes, or overrides merged over a shipped one
--
-- A theme file:
--   plugin           "owner/repo" (lazy.nvim)
--   spec             extra lazy.nvim spec fields (optional), e.g. { name = "catppuccin" }
--   module           module whose setup(opts) is called (optional; no setup if nil)
--   colorscheme      base colorscheme name
--   variants         list of variants; variant "x" -> :colorscheme <colorscheme>-x
--   default_variant  variant used when none is given (optional)
--   light_variants   variants that are light; `background` is set to match before
--                    applying (some themes pick their palette from it)
--   opts             default options for setup(); merged with settings.theme.opts[<name>]
--
-- Only the active theme loads at startup. Others load on demand the first time
-- they are applied (lazy.nvim loads colorschemes automatically).
--
-- Per language: `theme` and `highlights` in a language spec, or
-- settings.theme.per_language. See docs/05-themes.md.
local util = require("core.util")
local settings = require("core.settings")

local M = {}

local themes = {} -- name -> theme table
local names = {}

do
  local all, seen = {}, {}
  for _, n in ipairs(vim.list_extend(util.discover("themes"), util.discover_user("themes"))) do
    if not seen[n] then
      seen[n] = true
      table.insert(all, n)
    end
  end
  table.sort(all)
  for _, n in ipairs(all) do
    local t = util.merge(util.try_require("themes." .. n) or {}, util.user_require("themes." .. n) or {})
    if type(t.plugin) == "string" and type(t.colorscheme) == "string" then
      t.name = n
      t.opts = util.merge(t.opts, settings.theme.opts[n])
      themes[n] = t
      table.insert(names, n)
    else
      vim.notify(("[themes] %s skipped: needs `plugin` and `colorscheme`"):format(n), vim.log.levels.ERROR)
    end
  end
end

--- Turn a theme value into a colorscheme name and its theme (nil for plain colorschemes).
--- Accepts "kanagawa", "kanagawa-dragon", { name = "kanagawa", variant = "dragon" },
--- or any other colorscheme name ("habamax").
---@param value string|{name:string, variant?:string}
---@return string colorscheme, table|nil theme, string|nil variant
function M.resolve(value)
  local name, variant
  if type(value) == "table" then
    name, variant = value.name, value.variant
  else
    name = value
  end

  local t = themes[name]
  if not t then
    -- "<theme>-<variant>" form
    for _, th in pairs(themes) do
      for _, v in ipairs(th.variants or {}) do
        if name == th.colorscheme .. "-" .. v then
          return name, th, v
        end
      end
    end
    return name, nil -- plain colorscheme, not managed here
  end

  variant = variant or t.default_variant
  if variant then
    if t.variants and not vim.tbl_contains(t.variants, variant) then
      vim.notify(
        ("[themes] %s has no variant %q (have: %s)"):format(name, variant, table.concat(t.variants, ", ")),
        vim.log.levels.WARN
      )
      variant = t.default_variant
    end
    if variant then
      return t.colorscheme .. "-" .. variant, t, variant
    end
  end
  return t.colorscheme, t
end

-- The theme used when the focused buffer has no language theme.
-- Starts from settings; :Theme changes it for the session.
M.global = { name = settings.theme.name, variant = settings.theme.variant }
local applied -- colorscheme name currently active
local applying = false -- true while this module runs :colorscheme
local pending = false -- a refresh is scheduled

--- Apply a theme value (see resolve). No-op if already applied.
function M.apply(value)
  local cs, t, variant = M.resolve(value)
  if cs == applied or applying then
    return true
  end
  applying = true -- also covers the reload that changing 'background' triggers
  local ok, err = pcall(function()
    if t then
      local bg = vim.tbl_contains(t.light_variants or {}, variant) and "light" or "dark"
      if vim.o.background ~= bg then
        vim.o.background = bg
      end
    end
    vim.cmd.colorscheme(cs)
  end)
  applying = false
  if not ok then
    vim.notify(("[themes] cannot apply %q: %s"):format(cs, err), vim.log.levels.ERROR)
    return false
  end
  applied = cs
  return true
end

--- lazy.nvim specs for every theme. Only the active global theme is loaded at startup.
function M.plugin_specs()
  local _, active = M.resolve(M.global)
  local out = {}
  for _, n in ipairs(names) do
    local t = themes[n]
    local spec = vim.tbl_extend("force", {
      t.plugin,
      lazy = t ~= active,
      priority = 1000,
      config = function()
        if t.module then
          require(t.module).setup(t.opts)
        end
      end,
    }, t.spec or {})
    table.insert(out, spec)
  end
  return out
end

-- Colorscheme lazy.nvim uses while installing plugins on first start
function M.install_colorschemes()
  return { (M.resolve(M.global)), "habamax" }
end

function M.names()
  return vim.deepcopy(names)
end

function M.get(name)
  return themes[name]
end

-- ---------------------------------------------------------------------------
-- Per-language theme and highlights
-- ---------------------------------------------------------------------------

local function lang_for(buf)
  return require("languages").for_filetype(vim.bo[buf].filetype)
end

-- Theme the focused buffer should have
local function desired(buf)
  if settings.theme.follow_language then
    local lang = lang_for(buf)
    if lang and lang.theme then
      return lang.theme
    end
  end
  return M.global
end

-- Re-evaluate the theme for the current window. Special windows (explorer,
-- pickers, floats, terminals) keep whatever theme is active.
function M.refresh()
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].buftype ~= "" or vim.api.nvim_win_get_config(0).relative ~= "" then
    return
  end
  M.apply(desired(buf))
end

local hl_ns = {} -- language name -> namespace id

local function set_lang_highlights(lang, ns)
  local groups = lang.highlights
  if type(groups) == "function" then
    local ok, res = pcall(groups)
    if not ok then
      vim.notify(("[%s] highlights failed: %s"):format(lang.name, res), vim.log.levels.WARN)
      return
    end
    groups = res
  end
  for group, hl in pairs(groups or {}) do
    vim.api.nvim_set_hl(ns, group, hl)
  end
end

-- Highlight namespace for a language (0 = global, i.e. no overrides)
local function ns_for(lang)
  if not (lang and lang.highlights) then
    return 0
  end
  if not hl_ns[lang.name] then
    hl_ns[lang.name] = vim.api.nvim_create_namespace("user_lang_hl_" .. lang.name)
    set_lang_highlights(lang, hl_ns[lang.name])
  end
  return hl_ns[lang.name]
end

-- Give every window showing `buf` its language's highlight namespace
local function update_windows(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  local ns = ns_for(lang_for(buf))
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    vim.api.nvim_win_set_hl_ns(win, ns)
  end
end

local function complete(arglead)
  local out = {}
  for _, n in ipairs(names) do
    table.insert(out, n)
    for _, v in ipairs(themes[n].variants or {}) do
      table.insert(out, n .. "-" .. v)
    end
  end
  return vim.tbl_filter(function(s)
    return vim.startswith(s, arglead)
  end, out)
end

--- Change the global theme for this session (does not touch settings files).
function M.set_global(value)
  local cs = M.resolve(value)
  if M.apply(value) then
    M.global = value
    vim.notify("Theme: " .. cs .. "  (session only; set theme in lua/user/settings.lua to keep it)")
  end
end

function M.pick()
  vim.ui.select(complete(""), { prompt = "Theme" }, function(choice)
    if choice then
      M.set_global(choice)
    end
  end)
end

--- Called once from init.lua, after plugins are set up.
function M.setup()
  M.apply(M.global)

  local group = vim.api.nvim_create_augroup("UserThemes", { clear = true })

  vim.api.nvim_create_autocmd({ "BufEnter", "FileType" }, {
    group = group,
    callback = function()
      -- Deferred: switching colorschemes (and lazy-loading the theme plugin)
      -- in the middle of opening a buffer can re-enter these events.
      if not pending then
        pending = true
        vim.schedule(function()
          pending = false
          M.refresh()
        end)
      end
    end,
  })

  vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType" }, {
    group = group,
    callback = function(ev)
      update_windows(ev.buf)
    end,
  })

  -- A colorscheme change resets highlights: rebuild the per-language overrides
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = function(ev)
      applied = ev.match
      -- A manual :colorscheme becomes the new global theme for this session
      if not applying then
        M.global = ev.match
      end
      for name, ns in pairs(hl_ns) do
        local lang = require("languages").get(name)
        if lang then
          set_lang_highlights(lang, ns)
        end
      end
    end,
  })

  vim.api.nvim_create_user_command("Theme", function(opts)
    if opts.args == "" then
      M.pick()
    else
      M.set_global(opts.args)
    end
  end, { nargs = "?", complete = complete, desc = "Switch theme for this session (no arg: pick)" })

  vim.api.nvim_create_user_command("ThemeFollowToggle", function()
    settings.theme.follow_language = not settings.theme.follow_language
    vim.notify("Per-language themes: " .. (settings.theme.follow_language and "ON" or "OFF"))
    M.refresh()
  end, { desc = "Toggle per-language theme switching" })
end

return M
