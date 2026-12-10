# 03 — Adding, changing, and removing plugins

> **Just for you?** Put the spec in `lua/user/plugins/<file>.lua` instead of `lua/plugins/`.
> It's gitignored, loads after the shipped plugins, and a spec for an existing plugin is
> merged into it. This doc covers changing the **shipped** plugins. See doc 11 for the user layer.

## Add a plugin

1. Create one file in `lua/plugins/`, named after the feature (e.g. `lua/plugins/markdown.lua`).
2. Return a list of lazy.nvim specs. lazy.nvim picks it up automatically. No other file changes.

Template:

```lua
-- One-line description of what this plugin does and its keymap prefix.
return {
  {
    "author/plugin-name",          -- GitHub owner/repo
    event = "VeryLazy",            -- when to load (see "Lazy loading" below)
    dependencies = { "x/y" },      -- optional, loaded first
    opts = {                       -- passed to require("plugin").setup(opts)
      -- options from the plugin's README
    },
    keys = {                       -- optional: keys that load the plugin
      { "<leader>xx", "<cmd>PluginCommand<cr>", desc = "Do the thing" },
    },
  },
}
```

3. Start Neovim and run `:Lazy install` (installs only what's missing; `:Lazy sync` would
   also update every other plugin past `lazy-lock.json`).
4. Commit `lua/plugins/<file>.lua` **and** `lazy-lock.json`.

## Choosing options

| Option | Use when |
|---|---|
| `opts = {...}` | plugin has a standard `setup(opts)` (most do) |
| `opts = function() return {...} end` | options depend on other modules |
| `config = function(_, opts) ... end` | custom setup logic needed |
| `main = "module"` | plugin's module name differs from its repo name |
| `lazy = false` | must load at startup (themes, things other plugins need at boot) |
| `priority = 1000` | must load before other plugins (themes get this automatically) |

## Lazy loading (keeps startup fast)

Pick the most specific trigger you can:

| Trigger | Example | Loads when |
|---|---|---|
| `event = "VeryLazy"` | statusline | after startup, fine default |
| `event = "InsertEnter"` | autopairs, completion | you start typing |
| `event = { "BufReadPre", "BufNewFile" }` | gitsigns, indent guides | a file is opened |
| `cmd = "Telescope"` | pickers | you run the command |
| `keys = {...}` | dap | you press the key |
| `ft = {"go"}` | Go-only plugin | you open a Go file |

Language-specific plugins go in the language file, not here (see doc 04).
Themes go in `lua/themes/` (see doc 05).

## Change a plugin's settings

Edit the `opts` table in its file. Then `:Lazy reload <name>` or restart Neovim.

Personal change without touching the shipped file:

```lua
-- lua/user/plugins/neo-tree.lua
return { { "nvim-neo-tree/neo-tree.nvim", opts = { window = { width = 30 } } } }
```

To find options, run `:help <plugin>` or open the plugin's README (`:Lazy` then `<enter>` on it).

## Remove a plugin

1. Delete its file in `lua/plugins/` (or remove the spec from a language file).
2. Restart, then run `:Lazy clean`.
3. Commit the change and the updated `lazy-lock.json`.

## Disable a plugin temporarily

Add `enabled = false` to its spec, or for yourself only, in `lua/user/plugins/`:

```lua
{ "author/plugin-name", enabled = false },
```

## Gotchas

- **Deleting a file is enough.** Lazy notices the removed spec. Run `:Lazy clean` to delete the files on disk.
- **A plugin that fails to load** shows an error in `:messages`. Check its README for required system tools.
- **Dependencies**: list them under `dependencies`, not as separate top-level specs, when only that plugin needs them.
