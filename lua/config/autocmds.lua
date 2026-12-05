-- General autocommands. Language-specific ones live in lua/languages/init.lua.

local function group(name)
  return vim.api.nvim_create_augroup(name, { clear = true })
end

-- Briefly highlight yanked text
vim.api.nvim_create_autocmd("TextYankPost", {
  group = group("UserYankHighlight"),
  callback = function()
    vim.hl.on_yank({ timeout = 150 })
  end,
})

-- Reopen files at the last cursor position
vim.api.nvim_create_autocmd("BufReadPost", {
  group = group("UserRestoreCursor"),
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    local lines = vim.api.nvim_buf_line_count(ev.buf)
    if mark[1] > 0 and mark[1] <= lines then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Let "q" close helper windows
vim.api.nvim_create_autocmd("FileType", {
  group = group("UserCloseWithQ"),
  pattern = { "help", "qf", "checkhealth", "lspinfo", "notify" },
  callback = function(ev)
    vim.bo[ev.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = ev.buf, silent = true, desc = "Close window" })
  end,
})

-- Apply per-language options and hooks (indent, custom setup) on FileType
require("languages").setup()
