-- Language registry.
--
-- Every file in this directory (except init.lua and _defaults.lua) describes ONE
-- built-in language. Which of them are ACTIVE is decided in one place:
--
--   settings.languages.enabled   (default list in lua/core/settings.lua, or "all")
--   + settings.languages.extra
--   + every new language in lua/user/languages/ (files with no built-in counterpart)
--   - settings.languages.disabled
--
-- Each active language is resolved as (deep-merged, lists REPLACED):
--
--   _defaults.lua  <-  languages/<name>.lua  <-  user/languages/<name>.lua
--
-- The result is exposed to the plugin files (lsp, formatting, linting, treesitter,
-- tools, lazy, themes). See docs/04 and docs/11.

local util = require("core.util")
local settings = require("core.settings")

local M = {}

local defaults = require("languages._defaults")

local builtin = util.discover("languages", { init = true, _defaults = true })
local builtin_set = {}
for _, n in ipairs(builtin) do
  builtin_set[n] = true
end
local user_files = util.discover_user("languages")
local user_set = {}
for _, n in ipairs(user_files) do
  user_set[n] = true
end

-- Problems found while resolving languages (reported at startup and by :checkhealth core)
M.problems = {}
local function problem(msg)
  table.insert(M.problems, msg)
  util.notify_once("lang:" .. msg, "[languages] " .. msg, vim.log.levels.WARN)
end

-- Decide which languages are active
local active = {}
do
  local cfg = settings.languages
  local base = cfg.enabled == "all" and builtin or cfg.enabled
  if type(base) ~= "table" then
    problem('languages.enabled must be a list or "all"')
    base = {}
  end
  for _, n in ipairs(vim.list_extend(vim.deepcopy(base), cfg.extra or {})) do
    if builtin_set[n] or user_set[n] then
      active[n] = true
    else
      problem(("unknown language %q in settings (available: %s)"):format(n, table.concat(builtin, ", ")))
    end
  end
  for _, n in ipairs(user_files) do
    if not builtin_set[n] then
      active[n] = true -- a new language you wrote is on unless disabled
    end
  end
  for _, n in ipairs(cfg.disabled or {}) do
    active[n] = nil
  end
end

-- Keys a language file may set (documented in _defaults.lua). They are part of the
-- public interface (docs/11): unknown keys are reported as typos.
local known_keys = {
  "filetypes",
  "requires",
  "options",
  "treesitter",
  "servers",
  "formatters",
  "formatter_opts",
  "linters",
  "linter_opts",
  "linter_conditions",
  "lint_on",
  "tools",
  "plugins",
  "setup",
  "dap",
  "health",
  "format_on_save",
  "semantic_tokens",
  "theme",
  "highlights",
}
-- Language keys that were renamed, old -> new. Like the renamed settings in
-- core/settings.lua: add an entry when a release renames a key, so existing
-- lua/user/languages/ files keep working (with a warning) for at least one release.
local renamed_keys = {}

--- Apply renamed keys to a language file's table (a copy is returned).
---@return table spec, string[] notes
local function migrate(spec, map)
  local notes = {}
  spec = vim.deepcopy(spec)
  for old, new in pairs(map or renamed_keys) do
    if spec[old] ~= nil then
      if spec[new] == nil then
        spec[new] = spec[old]
      end
      spec[old] = nil
      table.insert(notes, ("key %q was renamed to %q: it still works for now, please rename it"):format(old, new))
    end
  end
  return spec, notes
end

--- Check a resolved language (defaults <- built-in <- user, merged).
---@return string|nil error   the language can't be used
---@return string[] warnings  unknown keys
function M.check_spec(lang)
  local warnings = {}
  for key in pairs(lang) do
    if not vim.tbl_contains(known_keys, key) then
      table.insert(warnings, ("unknown key %q (typo?)"):format(tostring(key)))
    end
  end
  table.sort(warnings)
  local ok, err = pcall(function()
    vim.validate("filetypes", lang.filetypes, "table")
    for _, key in ipairs({
      "options",
      "treesitter",
      "servers",
      "formatters",
      "formatter_opts",
      "linters",
      "linter_opts",
      "linter_conditions",
      "tools",
      "requires",
      "plugins",
    }) do
      vim.validate(key, lang[key], "table", true)
    end
    vim.validate("setup", lang.setup, "function", true)
    vim.validate("dap", lang.dap, "function", true)
    vim.validate("health", lang.health, "function", true)
    vim.validate("highlights", lang.highlights, { "table", "function" }, true)
    vim.validate("theme", lang.theme, { "string", "table" }, true)
    vim.validate("format_on_save", lang.format_on_save, "boolean", true)
    vim.validate("semantic_tokens", lang.semantic_tokens, "boolean", true)
    vim.validate("lint_on", lang.lint_on, "table", true)
  end)
  if ok and #lang.filetypes == 0 then
    ok, err = false, "filetypes: expected a non-empty list"
  end
  return not ok and tostring(err) or nil, warnings
end
M._migrate = migrate

local function validate(name, lang)
  local err, warnings = M.check_spec(lang)
  for _, w in ipairs(warnings) do
    problem(("%s: %s"):format(name, w))
  end
  if err then
    problem(("%s skipped: %s"):format(name, err))
  end
  return err == nil
end

local langs = {} -- name -> resolved language table
local by_ft = {} -- filetype -> resolved language table
local names = {}

for _, name in ipairs(util.union(builtin, user_files)) do
  if active[name] then
    local core = builtin_set[name] and util.try_require("languages." .. name) or {}
    local user = user_set[name] and util.user_require("languages." .. name) or {}
    if type(user) == "table" then
      local notes
      user, notes = migrate(user)
      for _, n in ipairs(notes) do
        problem(("%s (lua/user/languages/%s.lua): %s"):format(name, name, n))
      end
    end
    local lang = util.merge(util.merge(defaults, core), user)
    if validate(name, lang) then
      lang.name = name
      -- settings.theme.per_language wins over a `theme` field in the language file
      lang.theme = settings.theme.per_language[name] or lang.theme
      langs[name] = lang
      table.insert(names, name)
      for _, ft in ipairs(lang.filetypes) do
        by_ft[ft] = lang
      end
    end
  end
end

-- Iterate enabled languages in name order
local function each(fn)
  for _, name in ipairs(names) do
    fn(langs[name])
  end
end

local function union(field)
  local out, dedup = {}, {}
  each(function(lang)
    for _, item in ipairs(lang[field] or {}) do
      if not dedup[item] then
        dedup[item] = true
        table.insert(out, item)
      end
    end
  end)
  return out
end

-- ---------------------------------------------------------------------------
-- Public API
-- ---------------------------------------------------------------------------

-- Active languages, sorted
function M.names()
  return vim.deepcopy(names)
end

-- Every built-in language (active or not), sorted
function M.available()
  return vim.deepcopy(builtin)
end

-- Requirements (executables) of a language that are missing from PATH
function M.missing_requirements(lang)
  return vim.tbl_filter(function(req)
    return not util.has_executable(req)
  end, lang.requires or {})
end

function M.get(name)
  return langs[name]
end

function M.for_filetype(ft)
  return by_ft[ft]
end

-- Treesitter parsers needed by all enabled languages
function M.treesitter_parsers()
  return union("treesitter")
end

-- Mason packages needed by all enabled languages (LSP servers, formatters, linters, debuggers)
function M.tools()
  return union("tools")
end

-- name -> { config = {...} } for vim.lsp.config
function M.servers()
  local out = {}
  each(function(lang)
    for server, spec in pairs(lang.servers or {}) do
      out[server] = spec
    end
  end)
  return out
end

-- The executable a server runs: the server spec's `bin` hint, else the first word of
-- its cmd (nil if cmd is a function and there is no hint)
function M.server_cmd(name)
  local spec = M.servers()[name]
  if spec and spec.bin then
    return spec.bin
  end
  local ok, cfg = pcall(function()
    return vim.lsp.config[name]
  end)
  local cmd = ok and cfg and cfg.cmd
  return type(cmd) == "table" and cmd[1] or nil
end

-- Enable (vim.lsp.enable) every server of active languages whose executable is
-- available. Servers that aren't installed yet are skipped instead of failing to
-- spawn on every file; core/tools.lua calls this again after Mason installs one.
local enabled_servers = {}

-- true if Mason is going to install `cmd` for a language that uses `server`: then we
-- wait for Mason's copy instead of starting a same-named binary from PATH (e.g.
-- rustup's rust-analyzer shim, which exists but fails without the component).
local function mason_will_provide(server, cmd)
  if settings.tools.auto_install == false then
    return false
  end
  local packages = vim.fn.stdpath("data") .. "/mason/packages/"
  for _, lang in pairs(langs) do
    if (lang.servers or {})[server] then
      for _, tool in ipairs(lang.tools or {}) do
        if tool == cmd and not vim.uv.fs_stat(packages .. tool) then
          return true
        end
      end
    end
  end
  return false
end

function M.enable_servers()
  local ready = {}
  for name in pairs(M.servers()) do
    if not enabled_servers[name] then
      local cmd = M.server_cmd(name)
      if cmd == nil or (util.executable(cmd) and not mason_will_provide(name, cmd)) then
        enabled_servers[name] = true
        table.insert(ready, name)
      end
    end
  end
  if #ready > 0 then
    vim.lsp.enable(ready)
  end
end

function M.server_enabled(name)
  return enabled_servers[name] == true
end

-- filetype -> list of conform formatter names
function M.formatters_by_ft()
  local out = {}
  each(function(lang)
    for _, ft in ipairs(lang.filetypes) do
      out[ft] = lang.formatters
    end
  end)
  return out
end

-- formatter name -> override table for conform (args, prepend_args, ...)
function M.formatter_overrides()
  local out = {}
  each(function(lang)
    for name, opts in pairs(lang.formatter_opts or {}) do
      out[name] = util.merge(out[name], opts)
    end
  end)
  return out
end

-- filetype -> list of nvim-lint linter names
function M.linters_by_ft()
  local out = {}
  each(function(lang)
    for _, ft in ipairs(lang.filetypes) do
      out[ft] = lang.linters
    end
  end)
  return out
end

-- linter name -> override table for nvim-lint (args, stdin, ...)
function M.linter_overrides()
  local out = {}
  each(function(lang)
    for name, opts in pairs(lang.linter_opts or {}) do
      out[name] = util.merge(out[name], opts)
    end
  end)
  return out
end

-- Linters that should run for `buf` right now: the language's linters, minus any
-- whose `linter_conditions[name](buf)` returns false (e.g. eslint without a config).
function M.linters_for_buf(buf)
  local lang = by_ft[vim.bo[buf].filetype]
  if not lang then
    return {}
  end
  local out = {}
  for _, name in ipairs(lang.linters or {}) do
    local cond = (lang.linter_conditions or {})[name]
    if not cond or cond(buf) then
      table.insert(out, name)
    end
  end
  return out
end

-- Lazy plugin specs declared by languages. Plugins without their own trigger
-- (event/cmd/keys/ft) are lazy-loaded on the language's filetypes.
function M.plugin_specs()
  local out = {}
  each(function(lang)
    for _, spec in ipairs(lang.plugins or {}) do
      local s = vim.tbl_extend("force", {}, spec)
      if not (s.ft or s.event or s.cmd or s.keys or s.lazy == false) then
        s.ft = lang.filetypes
      end
      table.insert(out, s)
    end
  end)
  return out
end

-- Called from plugins/dap.lua after nvim-dap loads. Each language may define `dap`
-- to register its debug adapter and launch configurations.
function M.dap_setup()
  each(function(lang)
    if lang.dap then
      local ok, err = pcall(lang.dap)
      if not ok then
        vim.notify(("[%s] debug setup failed: %s"):format(lang.name, err), vim.log.levels.WARN)
      end
    end
  end)
end

-- Called once from config/autocmds.lua. Applies each language's buffer options
-- and custom setup hook to buffers of its filetypes only.
function M.setup()
  local group = vim.api.nvim_create_augroup("UserLanguageSettings", { clear = true })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    callback = function(ev)
      local lang = by_ft[ev.match]
      if not lang then
        return
      end
      for key, value in pairs(lang.options or {}) do
        vim.bo[ev.buf][key] = value
      end
      require("core.tools").on_filetype(lang)
      if lang.setup then
        local ok, err = pcall(lang.setup, ev.buf)
        if not ok then
          vim.notify(("[%s] setup failed: %s"):format(lang.name, err), vim.log.levels.WARN)
        end
      end
    end,
  })
end

return M
