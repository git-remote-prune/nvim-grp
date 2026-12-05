-- Core editor options (vim.opt).
-- Language-specific indentation lives in lua/languages/ (see docs/04).
-- Personal overrides: `options = { ... }` in lua/user/settings.lua (applied at the end).
local settings = require("core.settings")

vim.g.mapleader = settings.leader
vim.g.maplocalleader = settings.localleader
vim.g.have_nerd_font = settings.ui.icons

-- Disable remote-plugin providers this config doesn't use (silences :checkhealth
-- warnings and skips startup work). Remove a line if you start using that language.
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_python3_provider = 0

local opt = vim.opt

-- UI
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.cursorline = true
opt.termguicolors = true
opt.scrolloff = 8
opt.wrap = false
opt.list = true
opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }
opt.splitright = true
opt.splitbelow = true
opt.confirm = true

-- Search
opt.ignorecase = true
opt.smartcase = true

-- Editing
opt.mouse = "a"
opt.clipboard = "unnamedplus" -- Linux/WSL needs wl-clipboard or xclip
opt.undofile = true
opt.completeopt = { "menu", "menuone", "noselect" }

-- Timing
opt.updatetime = 250
opt.timeoutlen = 300

-- Global indentation defaults. Each language overrides these in its own file
-- (see lua/languages/_defaults.lua), applied only to that language's buffers.
opt.tabstop = 2
opt.shiftwidth = 2
opt.softtabstop = 2
opt.expandtab = true

-- User overrides from lua/user/settings.lua
for name, value in pairs(settings.options) do
  local ok, err = pcall(function()
    opt[name] = value
  end)
  if not ok then
    vim.notify(("settings.options.%s: %s"):format(name, err), vim.log.levels.ERROR)
  end
end
