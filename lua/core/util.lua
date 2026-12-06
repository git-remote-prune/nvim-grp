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
-- Looking up programs is surprisingly expensive in WSL: PATH includes every Windows
-- PATH folder under /mnt/ (dozens of them), and each lookup of a program that isn't
-- installed checks all of them through the slow Windows-drive bridge (~100ms each).
-- Linux Neovim can't use the Windows programs there anyway, so in WSL those folders
-- are skipped. Results are cached until PATH changes or clear_executable_cache().
M.is_wsl = vim.fn.has("wsl") == 1
local exe_cache, exe_cache_path = {}, nil

--- Full path of an executable on PATH (WSL: ignoring /mnt/ folders), or nil.
---@param name string a program name, or a path (checked directly)
---@return string|nil
function M.exepath(name)
  if exe_cache_path ~= vim.env.PATH then
    exe_cache, exe_cache_path = {}, vim.env.PATH
  end
  if exe_cache[name] ~= nil then
    return exe_cache[name] or nil
  end
  local path
  if name:find("[/\\]") then
    path = vim.fn.executable(name) == 1 and name or nil
  elseif M.is_wsl then
    for dir in vim.gsplit(vim.env.PATH or "", ":", { plain = true }) do
      if dir ~= "" and not vim.startswith(dir, "/mnt/") and vim.fn.executable(dir .. "/" .. name) == 1 then
        path = dir .. "/" .. name
        break
      end
    end
  else
    path = vim.fn.exepath(name)
    path = path ~= "" and path or nil
  end
  exe_cache[name] = path or false
  return path
end

--- Whether a program is on PATH (cached; see exepath).
function M.executable(name)
  return M.exepath(name) ~= nil
end

--- True for a path on a Windows drive seen from WSL (/mnt/c, /mnt/d, ...). Linux tools
--- reach those through a slow bridge: whole-repo scans like `git status` take 10-100x
--- longer than on WSL's own filesystem.
---@param path? string defaults to the current directory
function M.on_windows_drive(path)
  return M.is_wsl and vim.startswith(vim.fs.normalize(path or vim.uv.cwd() or ""), "/mnt/")
end

--- Forget cached lookups, e.g. after Mason installed a tool.
function M.clear_executable_cache()
  exe_cache = {}
end

function M.has_executable(req)
  for _, name in ipairs(vim.split(req, "|", { plain = true })) do
    if M.executable(name) then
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
