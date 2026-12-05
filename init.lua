-- Entry point. Keep this file small: it only wires the config modules in order.
-- Order matters:
--   1. core.settings -> defaults merged with lua/user/settings.lua (everything reads this)
--   2. options       -> leader key + vim.opt (incl. settings.options)
--   3. keymaps       -> global maps
--   4. lazy          -> plugins (lua/plugins, languages, themes, lua/user/plugins)
--   5. autocmds, commands, macros -> may use plugins, so they come after lazy
--   6. themes        -> applies the theme, per-language switching
--   7. user          -> lua/user/init.lua: free-form personal Lua, runs last
-- Personal changes go in lua/user/ (gitignored). See docs/11-customizing.md.
require("core.settings")
require("config.options")
require("config.keymaps")
require("config.lazy")
require("config.autocmds")
require("config.commands")
require("config.macros")
require("core.themes").setup()
require("core.util").user_require()
