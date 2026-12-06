-- :checkhealth core  (also :ConfigHealth)
-- Checks everything this config needs, per active language, and the user settings.
local M = {}

local h = vim.health
local util = require("core.util")

-- Path of the first executable found for "a|b|c", or nil
local function find(req)
  for _, name in ipairs(vim.split(req, "|", { plain = true })) do
    if vim.fn.executable(name) == 1 then
      return vim.fn.exepath(name)
    end
  end
end

local function check_exe(req, why, level)
  local path = find(req)
  if path then
    h.ok(("`%s` found: %s"):format(req, path))
  else
    h[level or "warn"](("`%s` not found: %s"):format(req, why))
  end
end

local function neovim()
  h.start("Neovim")
  if vim.fn.has("nvim-0.11") == 1 then
    h.ok("Neovim " .. tostring(vim.version()))
  else
    h.error("Neovim 0.11+ required (vim.lsp.config), found " .. tostring(vim.version()))
  end
end

local function settings_check()
  h.start("Settings (lua/user/settings.lua)")
  local settings = require("core.settings")
  if vim.uv.fs_stat(util.user_dir .. "/settings.lua") then
    h.ok("found " .. util.user_dir .. "/settings.lua")
  else
    h.info("no user settings; using the defaults. Run :UserConfig to create them")
  end
  if #settings._problems == 0 then
    h.ok("no unknown keys or wrong types")
  end
  for _, p in ipairs(settings._problems) do
    h.warn(p, { "Compare with the defaults in lua/core/settings.lua or docs/11-customizing.md" })
  end
  for _, p in ipairs(require("languages").problems) do
    h.warn(p)
  end
end

local function core_tools()
  h.start("Core tools")
  local settings = require("core.settings")
  check_exe("git", "required to install plugins", "error")
  check_exe("rg", "Telescope live grep (<leader>fg) won't work")
  check_exe("fd|fdfind", "Telescope find files falls back to slower tools")
  check_exe("make", "telescope-fzf-native won't build (Telescope still works, slower sorting)")
  if settings.treesitter.auto_install then
    if find("tree-sitter") then
      check_exe("tree-sitter", "")
    else
      h.warn("`tree-sitter` CLI not found: it's installed with Mason at startup (needs curl/tar or PowerShell)", {
        "If that fails, install it yourself: see docs/02 (tree-sitter CLI)",
      })
    end
    check_exe(
      "cc|gcc|clang|cl|zig",
      "treesitter parsers need a C compiler (no syntax highlighting without one); see docs/02",
      "error"
    )
  else
    h.info("treesitter.auto_install = false: parsers are not installed automatically")
  end
  if vim.o.clipboard:find("unnamed") and vim.fn.has("clipboard") == 0 then
    h.warn("clipboard is set but no clipboard provider was found", {
      "Linux/WSL: install wl-clipboard (Wayland) or xclip (X11); WSL also works with win32yank",
    })
  end
  if settings.ui.icons then
    h.info("ui.icons = true: your terminal needs a Nerd Font (https://www.nerdfonts.com)")
  end
end

local function mason_prereqs()
  h.start("Mason (installer prerequisites)")
  check_exe("curl|wget", "Mason can't download packages", "error")
  check_exe("tar", "Mason can't unpack .tar.gz packages")
  check_exe("gzip|7z", "Mason can't unpack .gz packages (e.g. rust-analyzer)")
  if util.is_windows then
    check_exe("pwsh|powershell", "Mason uses PowerShell to unzip on Windows")
  else
    check_exe("unzip", "Mason can't unpack .zip packages")
  end
  h.info("For a full report run :checkhealth mason")
  local settings = require("core.settings")
  h.info("tools.auto_install = " .. vim.inspect(settings.tools.auto_install))
end

local function languages_check()
  local languages = require("languages")
  local tools = require("core.tools")
  local ok_reg, reg = pcall(require, "mason-registry")
  if ok_reg then
    pcall(reg.refresh) -- blocking without a callback
  end
  local mason_bin = vim.fs.normalize(vim.fn.stdpath("data") .. "/mason/bin")

  h.start("Languages")
  h.info("active: " .. table.concat(languages.names(), ", "))
  local inactive = vim.tbl_filter(function(n)
    return not languages.get(n)
  end, languages.available())
  if #inactive > 0 then
    h.info("available but off: " .. table.concat(inactive, ", ") .. "  (add to languages.extra to enable)")
  end

  for _, name in ipairs(languages.names()) do
    local lang = languages.get(name)
    h.start("Language: " .. name)

    for _, req in ipairs(lang.requires or {}) do
      check_exe(req, ("needed to install/run %s tools"):format(name), "error")
    end

    if ok_reg then
      local missing, unknown = tools.missing(lang)
      for _, t in ipairs(unknown) do
        h.error(("Mason has no package %q (typo in `tools`?)"):format(t))
      end
      if #missing == 0 and #unknown == 0 and #(lang.tools or {}) > 0 then
        h.ok("Mason tools installed: " .. table.concat(lang.tools, ", "))
      elseif #missing > 0 then
        h.warn("Mason tools missing: " .. table.concat(missing, ", "), {
          ":LangInstall " .. name,
          "If it fails, read :MasonLog and check the requirements above",
        })
      end
    end

    if lang.health then
      local ok, err = pcall(lang.health, h)
      if not ok then
        h.error(("%s: health function failed: %s"):format(name, err))
      end
    end

    for _, parser in ipairs(lang.treesitter or {}) do
      local has_parser = #vim.api.nvim_get_runtime_file("parser/" .. parser .. ".*", false) > 0
      if not has_parser then
        h.warn(("treesitter parser %q not installed (no syntax highlighting)"):format(parser), {
          ":TSInstall " .. parser,
        })
      elseif #vim.treesitter.query.get_files(parser, "highlights") == 0 then
        h.error(("treesitter parser %q has no highlight queries (no syntax highlighting)"):format(parser), {
          "Restart Neovim (missing queries are reinstalled at startup) or :TSInstall! " .. parser,
        })
      end
    end

    for server in pairs(lang.servers or {}) do
      local cmd = languages.server_cmd(server)
      if not cmd then
        h.info(("LSP %s: command is dynamic, not checked"):format(server))
      elseif vim.fn.executable(cmd) == 1 then
        local path = vim.fs.normalize(vim.fn.exepath(cmd))
        if path:sub(1, #mason_bin):lower() == mason_bin:lower() then
          h.ok(("LSP %s: %s"):format(server, path))
        else
          h.ok(("LSP %s: %s (from PATH, not Mason)"):format(server, path))
        end
        -- e.g. rustup's rust-analyzer shim exists but fails without the component
        -- No result (e.g. a slow wrapper like macOS /usr/bin/clangd timed out): skip the check
        local ok_run, res = pcall(function()
          return vim.system({ cmd, "--version" }, { text = true }):wait(5000)
        end)
        if ok_run and type(res) == "table" and res.code ~= 0 and (res.stderr or ""):lower():find("unknown binary") then
          h.error(("LSP %s: %s is a shim that can't run: %s"):format(server, path, vim.trim(res.stderr)), {
            ":LangInstall " .. name .. " (Mason's copy takes precedence on PATH)",
          })
        end
      else
        h.warn(("LSP %s: `%s` not executable (not installed yet?)"):format(server, cmd), { ":LangInstall " .. name })
      end
    end
  end
end

local function themes_check()
  h.start("Theme")
  local themes = require("core.themes")
  local cs, theme = themes.resolve(themes.global)
  if vim.tbl_contains(vim.fn.getcompletion("", "color"), cs) or theme then
    h.ok(("global theme: %s%s"):format(cs, theme and "" or " (not managed by lua/themes/)"))
  else
    h.error(
      ("global theme %q not found"):format(cs),
      { "Check theme.name in lua/user/settings.lua; :Theme lists themes" }
    )
  end
end

function M.check()
  neovim()
  settings_check()
  core_tools()
  mason_prereqs()
  languages_check()
  themes_check()
end

return M
