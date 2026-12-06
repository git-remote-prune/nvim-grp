-- Defaults inherited by every language. Each language file overrides only what differs.
--
-- Whether a language is active is NOT set here or in the language file: it's the
-- `languages` table in lua/core/settings.lua (defaults) / lua/user/settings.lua.
--
-- Keys a language file may set:
--   filetypes          list of Neovim filetypes (REQUIRED)
--   requires           executables that must be on PATH, e.g. { "go" } or { "python3|python" }
--                      (Mason needs them to install the tools; checked by :checkhealth core)
--   options            buffer-local vim.bo options, e.g. { tabstop = 4, expandtab = false }
--   treesitter         list of treesitter parser names
--   servers            { [lsp_server_name] = { config = { settings = {...} }, bin = "exe" } }
--                      `bin` (optional): executable to check when the cmd is a function
--   formatters         list of conform.nvim formatter names (run in order)
--   formatter_opts     { [formatter] = { args = {...} } }  conform overrides
--   linters            list of nvim-lint linter names
--   linter_opts        { [linter] = { args = {...} } }      nvim-lint overrides
--   linter_conditions  { [linter] = function(bufnr) -> bool }  run the linter only when true
--   lint_on            when linters run: any of "open", "save", "insert_leave"
--                      (default all three; <leader>ll always lints)
--   tools              list of Mason package names (installed per settings.tools.auto_install)
--   plugins            list of lazy.nvim specs, loaded on this language's filetypes
--   setup              function(bufnr) run on FileType for this language (optional)
--   dap                function() registers the debug adapter + launch configs (optional)
--   health             function(h) extra :checkhealth core checks; `h` is vim.health
--   format_on_save     false = never format this language on save (default: true)
--   semantic_tokens    false = ignore the LSP's semantic highlighting and keep the
--                      treesitter colours (default: true)
--   theme              colorscheme while editing this language, e.g. "kanagawa-dragon"
--                      or { name = "catppuccin", variant = "latte" } (see docs/05)
--   highlights         { [group] = hl } or function() -> table: highlight overrides for
--                      windows showing this language only (see docs/05)
--
-- Users override any of these without editing this directory: create
-- lua/user/languages/<name>.lua with only the keys to change (see docs/11).

return {
  format_on_save = true,
  semantic_tokens = true,
  lint_on = { "open", "save", "insert_leave" },
  options = {
    tabstop = 2,
    shiftwidth = 2,
    softtabstop = 2,
    expandtab = true,
  },
}
