-- Free-form personal Lua. Lives at lua/user/init.lua; runs LAST, after all plugins,
-- keymaps and commands are set up, so anything here wins.

-- Add a keymap:
-- vim.keymap.set("n", "<leader>xx", "<cmd>echo 'hi'<cr>", { desc = "Say hi" })

-- Remove a default keymap you don't like:
-- vim.keymap.del("n", "<C-d>")

-- Add a command:
-- vim.api.nvim_create_user_command("Hello", function() print("hello") end, {})
