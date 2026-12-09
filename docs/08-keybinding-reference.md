# 08 — Keybinding reference

Leader key is **Space**. Local leader is `\` (change both in `lua/user/settings.lua`).
Add, change, or remove keys for yourself in `lua/user/init.lua` (doc 11).
Press `<leader>` and wait: which-key shows the next choices.

## General

| Key | Mode | Action |
|---|---|---|
| `<Esc>` | n | Clear search highlight |
| `<leader>w` | n | Save |
| `<leader>q` | n | Quit (asks if unsaved) |
| `<leader>p` | x | Paste without overwriting register |
| `<Esc><Esc>` | t | Leave terminal mode |

## Window and movement

| Key | Mode | Action |
|---|---|---|
| `<C-h/j/k/l>` | n | Move focus between windows |
| `<C-Up/Down/Left/Right>` | n | Resize window |
| `<C-d>` / `<C-u>` | n | Half page down/up, cursor centred |
| `n` / `N` | n | Next/previous search, centred |
| `J` / `K` | v | Move selection down/up |
| `<` / `>` | v | Indent and keep selection |

## Buffers `<leader>b`

| Key | Action |
|---|---|
| `<S-h>` / `<S-l>` | Previous/next buffer |
| `<leader>bp` | Pick buffer |
| `<leader>bd` | Delete buffer |

## Find `<leader>f` (Telescope)

| Key | Action |
|---|---|
| `<leader>ff` | Find files |
| `<leader>fg` | Grep in project |
| `<leader>fb` | Buffers |
| `<leader>fr` | Recent files |
| `<leader>fh` | Help tags |
| `<leader>fk` | Keymaps |
| `<leader>fd` | Diagnostics |
| `<leader>fc` | Commands |

## Explorer

| Key | Action |
|---|---|
| `<leader>e` | Toggle file explorer (neo-tree) |

## Git `<leader>g`

| Key | Action |
|---|---|
| `]h` / `[h` | Next/previous hunk |
| `<leader>gs` | Stage hunk |
| `<leader>gr` | Reset hunk |
| `<leader>gp` | Preview hunk |
| `<leader>gb` | Blame line |
| `<leader>gd` | Diff this file |

## LSP `<leader>l` and `g`/`K`

| Key | Action |
|---|---|
| `gd` | Go to definition |
| `grr` | References (Telescope) |
| `gri` | Implementations (Telescope) |
| `grn` | Rename (Neovim built-in) |
| `gra` | Code action (Neovim built-in) |
| `gy` | Type definitions |
| `K` | Hover docs |
| `<leader>ls` | Document symbols |
| `<leader>lr` | Rename |
| `<leader>la` | Code action (n, v) |
| `<leader>ld` | Line diagnostics |
| `<leader>lf` | Format buffer (n, v) |
| `<leader>ll` | Lint buffer |
| `<leader>li` | LSP info |
| `<leader>lM` | Mason |

## Completion (insert mode)

| Key | Action |
|---|---|
| `<C-space>` | Show completion (press again for docs) |
| `<CR>` / `<C-y>` | Accept |
| `<Tab>` / `<S-Tab>` | Next/previous item; with the list closed, next/previous snippet field |
| `<C-n>` / `<C-p>`, `<Down>` / `<Up>` | Next/previous item |
| `<C-e>` | Hide completion |
| `<C-b>` / `<C-f>` | Scroll the docs window |
| `<C-k>` | Show/hide signature help |

## Terminal `<leader>t`

| Key | Action |
|---|---|
| `<leader>tf` | Floating terminal |
| `<leader>th` | Horizontal terminal |
| `<leader>tv` | Vertical terminal |

## Debug `<leader>d`

| Key | Action |
|---|---|
| `<leader>db` | Toggle breakpoint |
| `<leader>dc` | Continue / start |
| `<leader>di` | Step into |
| `<leader>do` | Step over |
| `<leader>dO` | Step out |
| `<leader>dr` | Open REPL |
| `<leader>dq` | Terminate |

## Commands `<leader>c`

| Key | Action |
|---|---|
| `<leader>cw` | Trim trailing whitespace |
| `<leader>cf` | Toggle format on save |
| `<leader>cl` | Language status |
| `<leader>cu` | Open user settings (`lua/user/settings.lua`) |
| `<leader>ch` | Config health check (`:checkhealth core`) |

## UI `<leader>u`

| Key | Action |
|---|---|
| `<leader>ut` | Pick theme (session only) |
| `<leader>uT` | Toggle per-language themes |

## Macros `<leader>m`

| Key | Action |
|---|---|
| `<leader>m1` | Run saved macro `s` (see `lua/config/macros.lua`) |
| `<leader>mm` then a register | Show macro keys |

Add more by editing `M.list` in `lua/config/macros.lua` (doc 06).

## Built-in Neovim keys you'll use

| Key | Action |
|---|---|
| `gc{motion}` / `gcc` | Toggle comment (built into Neovim 0.10+) |
| `ys{motion}{char}` | Add surround (nvim-surround), e.g. `ysiw"` |
| `cs{old}{new}` | Change surround, e.g. `cs"'` |
| `ds{char}` | Delete surround, e.g. `ds"` |
| `[d` / `]d` | Previous/next diagnostic |
| `<C-o>` / `<C-i>` | Jump back/forward |
| `qa` ... `q`, `@a` | Record / replay macro |
