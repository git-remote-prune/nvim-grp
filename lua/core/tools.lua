-- Installs each language's Mason tools (LSP servers, formatters, linters, debuggers).
--
-- settings.tools.auto_install:
--   "on_use"  -> the first time a file of the language is opened (default)
--   "startup" -> all enabled languages, shortly after startup
--   false     -> never; use :LangInstall [lang|all] or :Mason
--
-- A language whose `requires` (e.g. go, npm, dotnet) are missing from PATH is not
-- installed; you get one message naming what's missing instead of silent failures.
-- When a package finishes installing, servers are enabled and the language's open
-- buffers are re-initialised, so no restart is needed.
local util = require("core.util")
local settings = require("core.settings")

local M = {}

local handled = {} -- language name -> true once install was attempted this session
local installing = {} -- package name -> true
local handled_pending = {} -- language name -> true once a registry refresh was started

local function registry()
  local ok, reg = pcall(require, "mason-registry")
  return ok and reg or nil
end

--- Missing (not installed) Mason packages of a language.
---@return string[] missing, string[] unknown
function M.missing(lang)
  local reg = registry()
  if not reg then
    return {}, {}
  end
  local missing, unknown = {}, {}
  for _, name in ipairs(lang.tools or {}) do
    if not reg.has_package(name) then
      table.insert(unknown, name)
    elseif not reg.get_package(name):is_installed() then
      table.insert(missing, name)
    end
  end
  return missing, unknown
end

-- Re-run FileType for open buffers of the languages that use `pkg_name`, so LSP
-- clients, linters and setup hooks pick up the newly installed tool.
local function reinit_buffers(pkg_name)
  local languages = require("languages")
  for _, lname in ipairs(languages.names()) do
    local lang = languages.get(lname)
    if vim.tbl_contains(lang.tools or {}, pkg_name) then
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        local ft = vim.bo[buf].filetype
        if vim.api.nvim_buf_is_loaded(buf) and vim.tbl_contains(lang.filetypes, ft) then
          vim.api.nvim_buf_call(buf, function()
            vim.cmd.doautocmd({ "FileType", ft })
          end)
        end
      end
    end
  end
end

--- Install the tools of the given languages. Reports once per batch.
---@param langs table[] resolved language tables
---@param opts? { force?: boolean }  force = also retry languages already handled
function M.install(langs, opts)
  opts = opts or {}
  local reg = registry()
  if not reg then
    return
  end

  local todo = {}
  for _, lang in ipairs(langs) do
    if opts.force or not handled[lang.name] then
      handled[lang.name] = true
      local missing_reqs = require("languages").missing_requirements(lang)
      local missing = M.missing(lang)
      if #missing > 0 and #missing_reqs > 0 then
        util.notify_once(
          "reqs:" .. lang.name,
          ("%s: can't install %s, %s not found on PATH.\nInstall it, restart Neovim, see :checkhealth core"):format(
            lang.name,
            table.concat(missing, ", "),
            table.concat(missing_reqs, ", ")
          )
        )
      else
        vim.list_extend(todo, missing)
      end
    end
  end
  todo = vim.tbl_filter(function(name)
    return not installing[name] and not reg.get_package(name):is_installing()
  end, util.union(todo))
  if #todo == 0 then
    return
  end

  vim.notify("Installing: " .. table.concat(todo, ", "))
  local left, failed = #todo, {}
  for _, name in ipairs(todo) do
    installing[name] = true
    reg.get_package(name):install({}, function(success, err)
      vim.schedule(function()
        installing[name] = nil
        if not success then
          table.insert(failed, ("%s (%s)"):format(name, tostring(err):sub(1, 200)))
        end
        left = left - 1
        if left == 0 then
          if #failed > 0 then
            vim.notify(
              "Mason install failed:\n  " .. table.concat(failed, "\n  ") .. "\nSee :MasonLog and :checkhealth core",
              vim.log.levels.ERROR
            )
          else
            vim.notify("Installed: " .. table.concat(todo, ", "))
          end
        end
      end)
    end)
  end
end

-- Called from the languages FileType autocmd
function M.on_filetype(lang)
  if settings.tools.auto_install == "on_use" and not handled[lang.name] and registry() then
    if handled_pending[lang.name] then
      return
    end
    handled_pending[lang.name] = true
    -- refresh() makes sure the package registry is downloaded/up to date (async)
    registry().refresh(function()
      vim.schedule(function()
        M.install({ lang })
      end)
    end)
  end
end

function M.setup()
  local reg = registry()
  if not reg then
    return
  end

  -- Any successful Mason install (ours or from :Mason): enable servers that can now
  -- start and re-initialise affected buffers.
  reg:on("package:install:success", function(pkg)
    vim.schedule(function()
      util.clear_executable_cache()
      require("languages").enable_servers()
      reinit_buffers(pkg.name)
    end)
  end)

  if settings.tools.auto_install == "startup" then
    vim.api.nvim_create_autocmd("User", {
      pattern = "VeryLazy",
      once = true,
      callback = function()
        local languages = require("languages")
        reg.refresh(function()
          M.install(vim.tbl_map(languages.get, languages.names()))
        end)
      end,
    })
  end

  vim.api.nvim_create_user_command("LangInstall", function(o)
    local languages = require("languages")
    local list = (o.args == "" or o.args == "all") and languages.names() or vim.split(o.args, "%s+")
    local langs = {}
    for _, n in ipairs(list) do
      local lang = languages.get(n)
      if lang then
        table.insert(langs, lang)
      else
        vim.notify("Not an active language: " .. n, vim.log.levels.ERROR)
      end
    end
    reg.refresh(function()
      vim.schedule(function()
        M.install(langs, { force = true })
      end)
    end)
  end, {
    nargs = "*",
    complete = function()
      return vim.list_extend({ "all" }, require("languages").names())
    end,
    desc = "Install Mason tools for languages (default: all active)",
  })
end

return M
