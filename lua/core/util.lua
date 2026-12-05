-- Small helpers shared by the core modules. No plugins required.
local M = {}

M.config_dir = vim.fn.stdpath("config")
M.is_windows = vim.fn.has("win32") == 1

-- Where the user layer lives. Tests point these at a fixture with
--   nvim --cmd "lua vim.g.config_user_module = 'x'; vim.g.config_user_dir = '/abs/path'"
M.user_module = vim.g.config_user_module or "user"
M.user_dir = vim.g.config_user_dir or (M.config_dir .. "/lua/" .. M.user_module:gsub("%.", "/"))

-- A non-empty list. Empty tables count as dicts, so `{}` never wipes a table of settings.
local function is_list(t)
  return type(t) == "table" and next(t) ~= nil and vim.islist(t)
end
M.is_list = is_list

--- Deep-merge `override` into a copy of `base`.
--- Unlike vim.tbl_deep_extend, LISTS ARE REPLACED, not merged by index, so
--- `formatters = { "biome" }` over `{ "prettier", "eslint" }` gives `{ "biome" }`,
--- and `linters = {}` over a list clears it.
---@param base any
---@param override any
---@return any
function M.merge(base, override)
  if override == nil then
    return vim.deepcopy(base == nil and {} or base)
  end
  if type(base) ~= "table" or type(override) ~= "table" or is_list(override) or is_list(base) then
    return vim.deepcopy(override)
  end
  local out = vim.deepcopy(base)
  for k, v in pairs(override) do
    out[k] = M.merge(out[k], v)
  end
  return out
end

--- require() that returns nil when the module does not exist, but still reports
--- real errors (syntax errors, runtime errors) inside a module that does exist.
---@param modname string
---@return any|nil
function M.try_require(modname)
  local ok, result = pcall(require, modname)
  if ok then
    return result
  end
  if tostring(result):find("module '" .. modname .. "' not found", 1, true) then
    return nil
  end
  vim.notify(("Error loading %s:\n%s"):format(modname, result), vim.log.levels.ERROR)
  return nil
end

--- require() a module of the user layer, e.g. user_require("languages.go").
---@param sub? string
function M.user_require(sub)
  return M.try_require(sub and (M.user_module .. "." .. sub) or M.user_module)
end

--- Base names of every `*.lua` file in an absolute directory (sorted).
---@param dir string
---@param skip? table<string, boolean>
---@return string[]
function M.discover_dir(dir, skip)
  local out = {}
  if not vim.uv.fs_stat(dir) then
    return out
  end
  for name, kind in vim.fs.dir(dir) do
    local base = name:match("^(.+)%.lua$")
    if (kind == "file" or kind == "link") and base and not (skip and skip[base]) then
      table.insert(out, base)
    end
  end
  table.sort(out)
  return out
end

--- Base names of every `*.lua` file in lua/<path>/ of this config.
---@param path string e.g. "languages"
---@param skip? table<string, boolean>
function M.discover(path, skip)
  return M.discover_dir(M.config_dir .. "/lua/" .. path, skip)
end

--- Base names of every `*.lua` file in <user layer>/<sub>/.
---@param sub string e.g. "languages"
function M.discover_user(sub)
  return M.discover_dir(M.user_dir .. "/" .. sub)
end

--- Sorted union of string lists.
function M.union(...)
  local out, seen = {}, {}
  for _, list in ipairs({ ... }) do
    for _, item in ipairs(list) do
      if not seen[item] then
        seen[item] = true
        table.insert(out, item)
      end
    end
  end
  table.sort(out)
  return out
end

--- true if a requirement is on PATH. "python3|python" = any of them.
---@param req string
function M.has_executable(req)
  for _, name in ipairs(vim.split(req, "|", { plain = true })) do
    if vim.fn.executable(name) == 1 then
      return true
    end
  end
  return false
end

--- Notify once per session per key.
local notified = {}
function M.notify_once(key, msg, level)
  if notified[key] then
    return
  end
  notified[key] = true
  vim.schedule(function()
    vim.notify(msg, level or vim.log.levels.WARN)
  end)
end

return M
