# 09 — Lua cheatsheet for this config

Lua is small. You only need about ten things to maintain this config. Each section below shows
the Lua and points to where this config uses it.

## 1. Values and variables

```lua
local name = "neovim"          -- string (double or single quotes, or [[long text]])
local count = 4                -- number (no integer/float split)
local on = true                -- boolean: true / false
local nothing = nil            -- nil = no value

-- `local` keeps a variable inside its file. Always use it, unless you mean a global.
```

Comments: `-- single line` and `--[[ block ]]`.

## 2. Tables (Lua's only data structure)

A table is both a list and a dictionary.

```lua
local list = { "go", "rust", "zig" }          -- list: indexes start at 1
print(list[1])                                -- "go"

local dict = { tabstop = 4, expandtab = false }  -- dictionary: key = value
print(dict.tabstop)                           -- 4
print(dict["expandtab"])                      -- false

local mixed = { "a", key = "b" }              -- both at once (rare)
```

Used in this config: every language file is a table. `opts = { ... }` is a table.

### Iterate

```lua
for i, v in ipairs(list) do                   -- list in order
  print(i, v)
end

for k, v in pairs(dict) do                    -- any table, order not guaranteed
  print(k, v)
end
```

### Helpful functions

| Function | Does |
|---|---|
| `vim.tbl_contains(t, x)` | is `x` in list `t`? |
| `vim.tbl_keys(t)` | list of keys |
| `vim.deepcopy(t)` | full copy |
| `vim.tbl_extend("force", a, b)` | shallow merge, `b` wins |
| `vim.tbl_deep_extend("force", a, b)` | deep merge, `b` wins (used in `languages/init.lua`) |
| `vim.list_extend(a, b)` | append all of `b` to `a` |

## 3. Functions

```lua
local function add(a, b)
  return a + b
end

local greet = function(who)
  return "hello " .. who            -- .. joins strings
end

-- Callback passed as an argument (very common in this config)
vim.keymap.set("n", "<leader>x", function()
  print("pressed")
end, { desc = "Example" })
```

## 4. Conditionals and loops

```lua
if vim.g.disable_autoformat then
  return
elseif x == 2 then
  -- ...
else
  -- ...
end

for i = 1, 10 do print(i) end     -- 1 to 10 inclusive
while cond do ... end
```

Operators: `==` `~=` (not equal) `and` `or` `not`. `..` concatenates strings. `#t` is list length.

Falsy values: only `nil` and `false`. `0` and `""` are **true** in Lua.

```lua
local name = opts.name or "default"   -- common idiom: fallback
```

## 5. Modules: `require`

```lua
local telescope = require("telescope")          -- loads lua/telescope.lua or a plugin module
local languages = require("languages")          -- lua/languages/init.lua
local go = require("languages.go")              -- lua/languages/go.lua
```

`require` loads a file once and caches it. Dots map to folders.

Return a table from a module to export things:

```lua
local M = {}
function M.hello() return "hi" end
return M
```

Used in: `lua/languages/init.lua`, `lua/config/macros.lua`.

## 6. Safe calls: `pcall`

```lua
local ok, mod = pcall(require, "jdtls")     -- ok = true/false, mod = module or error text
if not ok then return end
```

Use `pcall` when something might not exist yet (a plugin not installed, a parser not built).
Used in: `plugins/treesitter.lua`, `languages/java.lua`, `init.lua`.

## 7. Neovim options

```lua
vim.opt.number = true                   -- window/global option, same as :set number
vim.opt.listchars = { tab = "» " }      -- lists/tables as values
vim.opt.completeopt:append("menu")      -- add to a list-valued option
vim.g.mapleader = " "                   -- global variable (vim.g.name)
vim.bo[buf].tabstop = 4                 -- buffer-local option (buf = buffer number)
vim.wo.wrap = false                     -- window-local option
```

| Prefix | Scope | Example |
|---|---|---|
| `vim.opt` | window/global (settings) | `vim.opt.number` |
| `vim.g` | global variable | `vim.g.mapleader` |
| `vim.bo` | buffer option | `vim.bo.filetype` |
| `vim.wo` | window option | `vim.wo.wrap` |
| `vim.b` | buffer variable | `vim.b.disable_autoformat` |

Used in: `config/options.lua`, `languages/init.lua` (FileType autocmd).

## 8. Keymaps

```lua
vim.keymap.set(mode, lhs, rhs, opts)

vim.keymap.set("n", "<leader>w", "<cmd>write<cr>", { desc = "Save" })
vim.keymap.set("n", "<leader>x", function() print("hi") end, { desc = "Hi" })
vim.keymap.set({ "n", "v" }, "<leader>la", vim.lsp.buf.code_action, { desc = "Code action" })

-- buffer-only keymap
vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = buf, desc = "Definition" })
```

| Part | Meaning |
|---|---|
| `mode` | `"n"`, `"i"`, `"v"`, `"x"`, `"t"`, `"c"`, or a list |
| `lhs` | key pressed |
| `rhs` | command string (`"<cmd>...<cr>"`) or Lua function |
| `opts` | `desc` (required for which-key), `buffer = n` (buffer-only), `silent` |

`<cmd>...<cr>` runs an Ex command. Use a function for anything longer than one line.

## 9. Autocommands

```lua
local group = vim.api.nvim_create_augroup("MyGroup", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = "go",                         -- optional: only this filetype
  callback = function(ev)
    -- ev.buf = buffer number, ev.match = filetype
    vim.bo[ev.buf].tabstop = 4
  end,
})
```

`clear = true` on the group means reloading the file does not duplicate autocmds.

Common events: `BufWritePre` (before save), `BufReadPost` (after open), `FileType`,
`LspAttach`, `TextYankPost`, `InsertEnter`, `InsertLeave`.

Used in: `config/autocmds.lua`, `plugins/lsp.lua` (LspAttach), `languages/init.lua` (FileType).

## 10. User commands

```lua
vim.api.nvim_create_user_command("Hello", function(opts)
  -- opts.args = text after the command name (if nargs is set)
  print("hello " .. opts.args)
end, { nargs = "?", desc = "Say hello" })
```

`nargs`: `0` (none, default), `1` (exactly one), `"?"` (optional), `"*"` (any).

Used in: `config/commands.lua`, `config/macros.lua`.

## 11. Strings

```lua
local s = "tab: " .. tostring(4)                       -- concatenate
local f = ("%-11s %s"):format("go", "gopls")          -- format
local parts = vim.split("a,b,c", ",", { plain = true }) -- {"a","b","c"}
local joined = table.concat({ "a", "b" }, ", ")       -- "a, b"
local hit = s:find("tab", 1, true)                    -- plain find
```

## 12. Calling vim.fn (Vimscript functions)

```lua
local root = vim.fn.stdpath("config")        -- ~/.config/nvim
local ok = vim.fn.executable("make") == 1    -- 1 means yes
local view = vim.fn.winsaveview()
vim.fn.winrestview(view)
```

`vim.fn.<name>` calls any Vimscript function. `vim.cmd("...")` runs an Ex command.

```lua
vim.cmd("write")                             -- same as :write
vim.cmd.colorscheme("tokyonight")            -- nicer form for commands with args
```

## 13. Notifications and printing

```lua
print("debug value:", x)                     -- shows in :messages
vim.notify("saved", vim.log.levels.INFO)     -- nicer popup
vim.print(some_table)                        -- pretty-print a table
```

Inspect a value anytime with `:lua vim.print(require("languages").names())`.

## 14. Lazy.nvim spec patterns used in this config

```lua
return {
  {
    "owner/repo",              -- first item is the repo
    event = "VeryLazy",        -- trigger (also: cmd, keys, ft, lazy = false)
    dependencies = { "x/y" },
    opts = { ... },            -- passed to setup()
    config = function(_, opts) -- custom setup; `opts` is the resolved opts table
      require("repo").setup(opts)
    end,
    keys = {
      { "<leader>x", "<cmd>Cmd<cr>", desc = "Do it" },
    },
  },
}
```

`opts` can also be a function: `opts = function() return { ... } end`.

## 15. Common mistakes

| Mistake | Symptom | Fix |
|---|---|---|
| Forgot `local` | variable leaks into other files | `local x = ...` |
| `=` vs `==` | assignment where you meant comparison | `==` compares |
| `.` vs `:` | `obj.method()` vs `obj:method()` | `:` passes `obj` as the first argument |
| Missing `end` | "unexpected symbol" or "'end' expected" | count `function`, `if`, `for`, `do` vs `end` |
| `0` is truthy | `if count then` runs for 0 | use `if count ~= 0 then` |
| Indexing from 0 | `list[0]` is nil | lists start at `1` |
| Table key typo | silently nil | check spelling, use `vim.inspect` |

## 16. Debugging a config

```vim
:messages                                     " errors from startup
:lua vim.print(require("languages").names())  " inspect data
:lua vim.print(vim.lsp.get_clients())         " attached LSP clients
:checkhealth                                  " what's missing
:Lazy                                         " plugin status
```

Print the value of any option or variable:

```vim
:echo &tabstop          " option
:echo g:mapleader       " global variable
:lua print(vim.bo.filetype)
```

## 17. Learn more

- `:help lua-guide` — Lua in Neovim, official
- `:help lua` — Lua reference inside Neovim
- `:help vim.keymap.set`, `:help nvim_create_autocmd`, `:help vim.lsp.config`
- https://www.lua.org/pil/ — Programming in Lua (free book)
- https://neovim.io/doc/user/lua-guide.html
