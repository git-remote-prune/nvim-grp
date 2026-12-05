-- Saved macros.
--
-- A macro is just the contents of a register. This file stores them so they
-- survive restarts and can be committed to git.
--
-- Workflow:
--   1. Record:  qs ... q           (records into register "s")
--   2. Inspect: :MacroShow s       (prints the keys in a pasteable form)
--   3. Paste the keys into M.list below and restart Neovim.
--   4. Use:     <leader>m1 (or whatever key you bound)
--
-- Fields:
--   register  single letter a-z used as the macro's storage
--   keys      the keystrokes; write special keys as <Esc>, <CR>, <C-x>, etc.
--   key       the key that runs the macro
--   desc      shown in which-key / :map

local M = {}

M.list = {
  {
    register = "s",
    keys = "A;<Esc>j",
    key = "<leader>m1",
    desc = "Append ; to line and move down",
  },
}

for _, m in ipairs(M.list) do
  vim.fn.setreg(m.register, vim.api.nvim_replace_termcodes(m.keys, true, false, true))
  vim.keymap.set("n", m.key, "@" .. m.register, { desc = "Macro: " .. m.desc })
end

vim.api.nvim_create_user_command("MacroShow", function(opts)
  local text = vim.fn.keytrans(vim.fn.getreg(opts.args))
  vim.notify(("register %s: %s"):format(opts.args, text))
end, { nargs = 1, desc = "Show a register's macro keys in readable form" })

vim.keymap.set("n", "<leader>mm", function()
  local reg = vim.fn.getcharstr()
  vim.cmd("MacroShow " .. reg)
end, { desc = "Show macro in register" })

return M
