# 01 — Overview

## Philosophy

1. **One file, one responsibility.** A plugin, a language, a theme, or a macro each has its own file.
2. **Languages are isolated.** Changing Go settings cannot affect TypeScript, because each language
   lives in its own file and applies its settings only to its own filetypes.
3. **Pay only for what you use.** Plugins load lazily (on a keypress, a filetype, or an event).
   Language servers start only when you open a file of that language.
4. **Personal taste stays out of the shared code.** Everything you customize lives in `lua/user/`
   (gitignored), so pulling updates never conflicts. See doc 11.
5. **Same pattern everywhere.** Languages and themes are each one data file in a directory that
   is discovered automatically. A same-named file in `lua/user/` is merged over the shipped one.

## Layout

```
.
├── init.lua                    entry point: loads config modules in order
├── lazy-lock.json              pinned plugin versions (commit this)
├── .stylua.toml                Lua formatter settings (for editing this config)
├── .gitignore
├── README.md
├── docs/                       these guides
├── examples/user/              templates for lua/user/ (copy what you need)
├── tests/                      headless test suite (tests/run.sh) + fixture user layer
├── scripts/                    install.sh (Linux, macOS, WSL), install.ps1 (Windows)
├── .github/                    CI, releases, weekly plugin updates (doc 12)
├── CHANGELOG.md
│
├── lua/core/                   framework code; reads settings, no plugins of its own
│   ├── settings.lua            defaults for every setting + merge of lua/user/settings.lua
│   ├── themes.lua              theme registry, per-language switching, :Theme
│   ├── tools.lua               Mason installs per language (on use), :LangInstall
│   ├── health.lua              :checkhealth core
│   ├── dap.lua                 helpers for language debug configs (background build)
│   └── util.lua                merge (lists replace), discover, try_require, cached exepath
│
├── lua/config/                 core Neovim setup, NO plugins
│   ├── options.lua             vim.opt settings, leader key
│   ├── keymaps.lua             global keymaps
│   ├── autocmds.lua            autocommands (yank highlight, cursor restore, ...)
│   ├── lazy.lua                bootstraps lazy.nvim, registers plugins
│   ├── commands.lua            custom :commands and their keymaps
│   └── macros.lua              saved macros (committed to git)
│
├── lua/plugins/                one file per feature (auto-loaded by lazy.nvim)
│   ├── treesitter.lua          syntax highlighting
│   ├── lsp.lua                 mason, LSP servers, diagnostics, LSP keymaps
│   ├── completion.lua          blink.cmp + LuaSnip
│   ├── telescope.lua           fuzzy finder
│   ├── neo-tree.lua            file explorer
│   ├── git.lua                 gitsigns
│   ├── formatting.lua          conform.nvim (format on save)
│   ├── linting.lua             nvim-lint
│   ├── ui.lua                  lualine, bufferline, which-key, indent guides, surround, autopairs
│   ├── terminal.lua            toggleterm
│   └── dap.lua                 debugger core
│
└── lua/languages/              one file per language (auto-discovered)
    ├── init.lua                registry: merges languages, exposes data to plugins
    ├── _defaults.lua           settings every language inherits
    ├── go.lua  rust.lua  java.lua  csharp.lua  typescript.lua  zig.lua  sql.lua  lua.lua
    ├── python.lua  cpp.lua  bash.lua  json.lua  yaml.lua  markdown.lua   (available, off)
│
├── lua/themes/                 one file per theme (auto-discovered)
│   ├── tokyonight.lua  catppuccin.lua  kanagawa.lua
│
└── lua/user/                   YOUR layer, gitignored (doc 11)
    ├── settings.lua            theme, options, ui, disabled languages
    ├── init.lua                personal keymaps/commands (runs last)
    ├── languages/  plugins/  themes/   overrides and additions
```

## How the pieces connect

```
lua/user/settings.lua ─────► core/settings.lua ───► read by options, plugins, themes, languages

lua/languages/_defaults ┐
lua/languages/go.lua ───┼──► languages/init.lua ──┬──► plugins/lsp.lua        (servers + Mason tools)
lua/user/languages/*.lua┘   (merged in that       ├──► plugins/formatting.lua (formatters by filetype)
                             order, lists replace) ├──► plugins/linting.lua    (linters by filetype)
                                                   ├──► plugins/treesitter.lua (parsers)
                                                   ├──► config/lazy.lua        (language plugins)
                                                   ├──► core/themes.lua        (per-language theme)
                                                   └──► FileType autocmd       (indent, setup hooks)

lua/themes/*.lua ───────┬──► core/themes.lua ─────┬──► config/lazy.lua        (theme plugins)
lua/user/themes/*.lua ──┘                          └──► :Theme, BufEnter switching

lua/plugins/*  + language plugins + themes + lua/user/plugins/*  ──► lazy.nvim (same name = merged)
```

## Load order (what happens at startup)

1. `core.settings` merges the defaults with `lua/user/settings.lua`.
2. `config.options` sets the leader key and options (then `settings.options`).
3. `config.keymaps` registers global maps.
4. `config.lazy` bootstraps lazy.nvim with `lua/plugins/*`, language plugins, themes, and `lua/user/plugins/*`.
5. `config.autocmds` registers autocommands and applies per-language FileType settings.
6. `config.commands` and `config.macros` register commands and macros.
7. `core.themes` applies the theme and sets up per-language switching.
8. `lua/user/init.lua` runs last, if present.

## Where do I change X?

For **yourself** (doc 11): everything goes in `lua/user/`. Run `:UserConfig` to start.

| I want to... | Personal (`lua/user/`) | For everyone (shipped defaults) |
|---|---|---|
| Change an option (line numbers, clipboard) | `options` in `settings.lua` | `lua/config/options.lua` |
| Change the theme | `theme` in `settings.lua` (doc 05) | `theme` defaults in `lua/core/settings.lua` |
| Theme per language | `theme.per_language` in `settings.lua` | `theme` in `lua/languages/<name>.lua` |
| Add a theme | `user/themes/<name>.lua` | `lua/themes/<name>.lua` |
| Add a shortcut or command | `user/init.lua` | `lua/config/keymaps.lua`, `commands.lua` |
| Add a plugin, or change/disable a shipped one | `user/plugins/*.lua` | `lua/plugins/` (doc 03) |
| Tune a language | `user/languages/<name>.lua` | `lua/languages/<name>.lua` (doc 04) |
| Add a language | `user/languages/<name>.lua` | `lua/languages/<name>.lua` |
| Turn languages on/off | `languages.extra` / `disabled` / `enabled` in `settings.lua` | `languages.enabled` in `lua/core/settings.lua` |
| Save a macro | | `lua/config/macros.lua` (doc 06) |
