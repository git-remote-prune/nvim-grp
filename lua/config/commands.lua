-- Custom user commands. Pattern:
--   1. write a function
--   2. register it with nvim_create_user_command
--   3. optionally bind it to a key under <leader>c (see docs/06)
local create = vim.api.nvim_create_user_command
local settings = require("core.settings")

-- Global format-on-save default comes from settings.format_on_save
if vim.g.disable_autoformat == nil then
  vim.g.disable_autoformat = not settings.format_on_save
end

create("TrimWhitespace", function()
  local view = vim.fn.winsaveview()
  vim.cmd([[silent! %s/\s\+$//e]])
  vim.fn.winrestview(view)
end, { desc = "Remove trailing whitespace in buffer" })

create("FormatToggle", function()
  vim.g.disable_autoformat = not vim.g.disable_autoformat
  vim.notify("Format on save: " .. (vim.g.disable_autoformat and "OFF" or "ON"))
end, { desc = "Toggle format on save (global)" })

create("LangStatus", function()
  local languages = require("languages")
  local lines = { "Active languages:" }
  for _, name in ipairs(languages.names()) do
    local lang = languages.get(name)
    table.insert(lines, ("  %-11s filetypes: %s"):format(name, table.concat(lang.filetypes, ", ")))
  end
  local off = vim.tbl_filter(function(n)
    return not languages.get(n)
  end, languages.available())
  if #off > 0 then
    table.insert(lines, "Available, off: " .. table.concat(off, ", ") .. "  (languages.extra in :UserConfig)")
  end
  table.insert(lines, "")
  local servers = {}
  for name in pairs(languages.servers()) do
    table.insert(servers, name .. (languages.server_enabled(name) and "" or " (not installed)"))
  end
  table.sort(servers)
  table.insert(lines, "Language servers: " .. table.concat(servers, ", "))
  table.insert(lines, "")
  table.insert(lines, "Theme: " .. (vim.g.colors_name or "?"))
  for _, name in ipairs(languages.names()) do
    local theme = languages.get(name).theme
    if theme then
      table.insert(lines, ("  %-11s theme: %s"):format(name, (require("core.themes").resolve(theme))))
    end
  end
  table.insert(lines, "")
  table.insert(lines, "Problems with tools or settings? :checkhealth core")
  vim.notify(table.concat(lines, "\n"))
end, { desc = "Show enabled languages, filetypes and servers" })

create("UserConfig", function()
  -- Open lua/user/settings.lua, creating it from examples/user/ on first use
  local util = require("core.util")
  local target = util.user_dir .. "/settings.lua"
  if not vim.uv.fs_stat(target) then
    vim.fn.mkdir(vim.fs.dirname(target), "p")
    local ok, err = vim.uv.fs_copyfile(util.config_dir .. "/examples/user/settings.lua", target)
    if not ok then
      vim.notify("Could not create " .. target .. ": " .. tostring(err), vim.log.levels.ERROR)
      return
    end
    vim.notify("Created lua/user/settings.lua. Restart Neovim after editing it.")
  end
  vim.cmd.edit(vim.fn.fnameescape(target))
end, { desc = "Open (or create) your personal settings file" })

create("ConfigHealth", "checkhealth core", { desc = "Check this config's requirements and settings" })

-- Keymaps for the commands above
vim.keymap.set("n", "<leader>cw", "<cmd>TrimWhitespace<cr>", { desc = "Trim trailing whitespace" })
vim.keymap.set("n", "<leader>cf", "<cmd>FormatToggle<cr>", { desc = "Toggle format on save" })
vim.keymap.set("n", "<leader>cl", "<cmd>LangStatus<cr>", { desc = "Language status" })
vim.keymap.set("n", "<leader>cu", "<cmd>UserConfig<cr>", { desc = "Open user settings" })
vim.keymap.set("n", "<leader>ch", "<cmd>checkhealth core<cr>", { desc = "Config health check" })
vim.keymap.set("n", "<leader>ut", "<cmd>Theme<cr>", { desc = "Pick theme (session)" })
vim.keymap.set("n", "<leader>uT", "<cmd>ThemeFollowToggle<cr>", { desc = "Toggle per-language themes" })
