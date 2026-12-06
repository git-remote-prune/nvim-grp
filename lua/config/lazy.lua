-- Bootstraps lazy.nvim and registers every plugin spec, in this order:
--   * lua/plugins/*.lua       -> general plugins (one file per feature)
--   * lua/languages/*.lua     -> plugins declared by enabled languages (lazy-loaded per filetype)
--   * lua/themes/*.lua        -> theme plugins (only the active theme loads at startup)
--   * lua/user/plugins/*.lua  -> user additions/overrides; specs with the same name are
--                                merged by lazy.nvim, so users can change opts or set
--                                `enabled = false` without editing the files above
-- Versions are pinned in lazy-lock.json (commit it so every machine matches).

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    error("Failed to clone lazy.nvim:\n" .. out)
  end
  -- Check out the commit pinned in lazy-lock.json. `Lazy restore` pins every plugin
  -- except lazy.nvim itself, so without this a fresh install runs a newer lazy.nvim
  -- and rewrites lazy-lock.json, leaving the clone with a local change.
  local ok, lock = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(vim.fn.stdpath("config") .. "/lazy-lock.json"), "\n"))
  end)
  local commit = ok and type(lock) == "table" and lock["lazy.nvim"] and lock["lazy.nvim"].commit
  if commit then
    vim.fn.system({ "git", "-C", lazypath, "checkout", "--quiet", commit })
  end
end
vim.opt.rtp:prepend(lazypath)

local util = require("core.util")
local themes = require("core.themes")

local spec = { { import = "plugins" } }
vim.list_extend(spec, require("languages").plugin_specs())
vim.list_extend(spec, themes.plugin_specs())
-- User plugin files are loaded last so their specs merge over the shipped ones
for _, name in ipairs(util.discover_user("plugins")) do
  local user_spec = util.user_require("plugins." .. name)
  if type(user_spec) == "table" then
    table.insert(spec, user_spec)
  end
end

require("lazy").setup({
  spec = spec,
  defaults = { lazy = false, version = false },
  install = { colorscheme = themes.install_colorschemes() },
  checker = { enabled = false }, -- update manually with :Lazy update
  rocks = { enabled = false }, -- no plugin here needs luarocks; silences hererocks errors
  change_detection = { notify = false },
  ui = { border = require("core.settings").ui.border },
  performance = {
    rtp = {
      disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" },
    },
  },
})
