# 06 — Keymaps, custom commands, and macros

## Where things live

Personal keymaps and commands go in `lua/user/init.lua` (gitignored, runs last). See doc 11.
The files below are the shipped defaults.

| Thing | File | Use for |
|---|---|---|
| Global keymaps | `lua/config/keymaps.lua` | Keys that don't belong to a plugin |
| Plugin keymaps | the plugin's file in `lua/plugins/` (`keys = {...}`) | Keys for one plugin |
| Language keymaps | `setup` in `lua/languages/<lang>.lua` | Keys that exist only for one language |
| Custom commands | `lua/config/commands.lua` | `:Commands` you write |
| Saved macros | `lua/config/macros.lua` | Recorded keystrokes that survive restarts |

## Add a global keymap

In `lua/config/keymaps.lua`:

```lua
map("n", "<leader>x", "<cmd>echo 'hi'<cr>", { desc = "Say hi" })
```

Arguments: mode (`n`, `i`, `v`, `x`, `t`), left-hand key, right-hand action, options.
Always set `desc` so the key shows in which-key.

Modes: `n` normal, `i` insert, `v` visual (incl. select), `x` visual only, `t` terminal, `c` command-line.

## Add a keymap for one language

In its `setup`:

```lua
setup = function(buf)
  vim.keymap.set("n", "<leader>lt", "<cmd>!go test ./...<cr>", { buffer = buf, desc = "Go: test" })
end,
```

`buffer = buf` limits the key to that buffer, so it doesn't leak into other languages.

## Add a custom command

In `lua/config/commands.lua`:

```lua
create("JsonPretty", function()
  vim.cmd("%!python -m json.tool")
end, { desc = "Pretty-print JSON in buffer" })

vim.keymap.set("n", "<leader>cj", "<cmd>JsonPretty<cr>", { desc = "Pretty JSON" })
```

Pattern: write a function, register it with `nvim_create_user_command`, bind a key under
`<leader>c` (Commands group).

Commands that exist today:

| Command | Key | Does |
|---|---|---|
| `:TrimWhitespace` | `<leader>cw` | Remove trailing spaces |
| `:FormatToggle` | `<leader>cf` | Turn format-on-save on or off |
| `:LangStatus` | `<leader>cl` | Show enabled languages, servers, and themes |
| `:UserConfig` | `<leader>cu` | Open (or create) `lua/user/settings.lua` |
| `:ConfigHealth` | `<leader>ch` | `:checkhealth core`: requirements, tools, settings |
| `:LangInstall [lang]` | | Install Mason tools for languages |
| `:Theme [name]` | `<leader>ut` | Switch theme for the session (no arg: picker) |
| `:ThemeFollowToggle` | `<leader>uT` | Turn per-language themes on or off |
| `:MacroShow {reg}` | `<leader>mm` then register | Show a macro's keys |

## Macros

A macro is the content of a register. Neovim has no separate macro system.

### Record and reuse (in one session)

| Step | Keys |
|---|---|
| Start recording into register `a` | `qa` |
| Do your edits | e.g. `A;<Esc>j` |
| Stop | `q` |
| Replay | `@a` |
| Replay 10 times | `10@a` |
| Replay on every line in selection | `:'<,'>normal @a` |

### Save a macro so it survives restarts

1. Record it: `qs ... q`.
2. Show the keys in a readable form: `:MacroShow s`
   (or press `<leader>mm`, then `s`). Example output: `register s: A;<Esc>j`.
3. Add it to `M.list` in `lua/config/macros.lua`:

   ```lua
   {
     register = "s",
     keys = "A;<Esc>j",
     key = "<leader>m1",
     desc = "Append ; to line and move down",
   },
   ```

4. Restart Neovim. Press `<leader>m1` to run it.

Rules:

- `register` must be a single letter `a`–`z`. Use a different letter for each macro.
- Write special keys as `<Esc>`, `<CR>`, `<Tab>`, `<C-x>`, `<leader>`.
- Use letters you don't reuse elsewhere to avoid overwriting a register by accident.
- `key` should start with `<leader>m` to stay in the Macros group.

### Edit a saved macro

Change its `keys` in `macros.lua`, then restart. To experiment first, run
`:let @s = "..."` or record over the register again, then update the file.

## Keymap conflicts

Find a key's current meaning:

```vim
:map <leader>x          " all modes
:verbose map <leader>x  " and where it was set
```

or press `<leader>fk` (Telescope keymaps).
