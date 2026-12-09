# 11 — Customizing (the user layer)

This config is opinionated, but nothing in it is fixed. Every personal change goes in
**`lua/user/`**, which is gitignored. You never edit the shipped files, so `git pull`
never conflicts with your changes.

```
lua/user/                     (gitignored; templates in examples/user/)
├── settings.lua              theme, options, UI, disabled languages, ...   (data only)
├── init.lua                  free-form Lua: keymaps, commands, autocmds    (runs last)
├── languages/<name>.lua      override a shipped language, or add a new one
├── plugins/<anything>.lua    add plugins, change a shipped plugin, or turn one off
└── themes/<name>.lua         register an extra theme (variants, :Theme completion)
```

Start with:

```vim
:UserConfig        " creates lua/user/settings.lua from the template and opens it   (<leader>cu)
```

or copy the whole template folder: `cp -r examples/user lua/user`, then delete what you don't need.
Restart Neovim after changing anything in `lua/user/`.

## How overrides are merged

Shipped value ← your value, deep-merged:

- **Tables** (`options`, `servers`, `theme`, ...) are merged **key by key**. Set only what changes.
- **Lists** (`formatters`, `linters`, `tools`, `filetypes`, `disabled`, ...) are **replaced**.
  `formatters = { "biome" }` means *only* biome, and `linters = {}` turns linting off.

## settings.lua

Every key and its default is in `lua/core/settings.lua`. Unknown keys and wrong types
(typos) are reported at startup and in `:checkhealth core`. Example:

```lua
return {
  theme = {
    name = "catppuccin",
    variant = "macchiato",
    opts = { catppuccin = { transparent_background = true } },
    per_language = { rust = "kanagawa-dragon", go = "tokyonight-day" },
  },
  ui = { border = "single", icons = false },        -- icons = false without a Nerd Font
  options = { relativenumber = false, wrap = true }, -- any vim.opt option
  format_on_save = false,
  languages = { extra = { "python" }, disabled = { "java", "csharp" } },
  tools = { auto_install = "startup" },
  leader = ",",
}
```

| Key | What it does |
|---|---|
| `leader`, `localleader` | Leader keys |
| `theme.name` / `theme.variant` | Global theme (see doc 05) |
| `theme.opts.<theme>` | Options passed to that theme's `setup()` |
| `theme.per_language.<lang>` | Theme while editing that language |
| `theme.follow_language` | `false` = never switch per language |
| `ui.border` | Border of floats: hover, diagnostics, completion, Mason, Lazy, terminal |
| `ui.icons` | `false` = plain-letter diagnostic signs, no statusline icons |
| `options` | `vim.opt` overrides, applied after `lua/config/options.lua` |
| `format_on_save` | Global default; `:FormatToggle` still works at runtime |
| `languages.enabled` | The active built-in languages (replaces the default list), or `"all"` |
| `languages.extra` | Built-in languages to add to the defaults, e.g. `{ "python" }` |
| `languages.disabled` | Languages to switch off (no LSP, no Mason install, no plugins) |
| `tools.auto_install` | `"on_use"` (default), `"startup"`, or `false` (doc 10) |
| `treesitter.auto_install` | `false` = don't install parsers automatically |

## init.lua (keymaps, commands, anything)

Runs after everything else, so it wins:

```lua
vim.keymap.set("n", "<leader>xx", "<cmd>echo 'hi'<cr>", { desc = "Say hi" })
vim.keymap.del("n", "<C-d>")                         -- remove a shipped mapping
vim.api.nvim_create_user_command("Hello", function() print("hello") end, {})
```

## languages/

A file with the same name as a shipped language is **merged over it**:

```lua
-- lua/user/languages/typescript.lua
return {
  formatters = { "biome" },
  linters = {},
  tools = { "typescript-language-server", "biome" },
  options = { tabstop = 4, shiftwidth = 4 },
  theme = "catppuccin-latte",
}
```

A file with a new name **adds a language** (`filetypes` is required). See
`examples/user/languages/ruby.lua`. All keys are listed in `lua/languages/_defaults.lua`
and doc 04. `:LangStatus` shows the result.

## plugins/

Imported by lazy.nvim **after** the shipped plugins. A spec for the same plugin is merged
into the shipped one:

```lua
-- lua/user/plugins/mine.lua
return {
  { "folke/todo-comments.nvim", event = "VeryLazy", opts = {} },        -- add
  { "nvim-neo-tree/neo-tree.nvim", opts = { window = { width = 30 } } }, -- change opts
  { "akinsho/bufferline.nvim", enabled = false },                       -- turn off
}
```

`opts` tables are deep-merged by lazy.nvim. `keys`, `config`, and similar fields replace the shipped ones.

## themes/

Register a theme so it works with variants, `theme.opts`, and `:Theme` completion. See
`examples/user/themes/rose-pine.lua` and doc 05.

## What stays stable (the public interface)

`lua/user/` is meant to survive updates. These parts are its **public interface**. A change to
any of them is a **breaking** change: it is listed under **BREAKING** in `CHANGELOG.md` with
what to change, and it gets a major version bump (doc 12).

| Stable | Where it's defined |
|---|---|
| Settings keys and their meaning | `lua/core/settings.lua` (`defaults`) |
| Language file keys | `lua/languages/_defaults.lua` (comment at the top), doc 04 |
| Language names (`go`, `rust`, `csharp`, ...) | file names in `lua/languages/` |
| Theme file keys and theme names | `lua/core/themes.lua` (comment at the top), `lua/themes/` |
| The user layer layout and load order | this doc: `settings.lua`, `init.lua` (runs last), `languages/`, `plugins/`, `themes/` |
| Commands and the keys in doc 08 | `:LangStatus`, `:LangInstall`, `:Theme`, `:UserConfig`, `:FormatToggle`, ... |
| The debug helpers shown in doc 04 | `require("core.dap").build_then` and `.ask_path` |

**Not** part of the interface, and free to change in any release:

- everything else you can `require` from `lua/core/`, `lua/config/`, `lua/plugins/` and
  `lua/languages/` (e.g. `core.util`). Copy a helper into `lua/user/` instead of requiring it.
- the options of shipped plugins (`opts` in `lua/plugins/`). A spec in `lua/user/plugins/`
  that changes them keeps working as long as the plugin is shipped, but the plugin's own
  options can change when the plugin is updated.
- which plugin provides a feature. If a shipped plugin is replaced, your overrides of it stop
  applying; the CHANGELOG says so.

**When a setting or language key is renamed**, your old name keeps working, with a warning,
for at least one release. The warning appears at startup and in `:checkhealth core`.

**Typos are caught.** Unknown keys in `settings.lua` and in `languages/*.lua` are reported at
startup and in `:checkhealth core`, so a renamed or misspelled key never fails silently.

After updating, run `:checkhealth core`. It reports anything in your user layer that no
longer matches (doc 07, *Updating this config*).

## Keeping your user layer in git

`lua/user/` is ignored so the shared repo stays clean. To version it anyway, either:

- make `lua/user/` its own git repo (`cd lua/user && git init`), or
- in your own fork, delete the `lua/user/` line from `.gitignore`.

## What is *not* in the user layer

If you change a shipped file (`lua/plugins/`, `lua/languages/`, `lua/config/`), you are
changing the defaults for everyone using this config. That's the right place for fixes and
new features; personal taste belongs in `lua/user/`.
