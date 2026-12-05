-- Loaded with --cmd (before init.lua): points the user layer at the test fixture
-- so tests never touch your real lua/user/.
local root = vim.fs.normalize(vim.fn.getcwd())
vim.g.config_user_module = "fixture_user"
vim.g.config_user_dir = root .. "/tests/fixtures/fixture_user"
package.path = root .. "/tests/fixtures/?.lua;" .. root .. "/tests/fixtures/?/init.lua;" .. package.path
vim.o.swapfile = false
vim.o.shada = ""
