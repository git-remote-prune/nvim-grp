# 04 — Languages, LSP servers, formatters, linters

Each language is **one file** in `lua/languages/`. It declares everything about that language:
filetypes, indentation, LSP server, formatter, linter, treesitter parser, Mason tools,
and extra plugins. Plugin files read from these, so you never edit `lsp.lua` to add a language.

## Layout of a language file

```lua
-- Go: gopls (LSP), gofumpt + goimports (format), golangci-lint (lint).
return {
  filetypes = { "go", "gomod", "gowork" },                -- REQUIRED: Neovim filetypes
  requires = { "go" },                                    -- executables needed on PATH
  options = { tabstop = 4, shiftwidth = 4, expandtab = false }, -- buffer-local, optional
  treesitter = { "go", "gomod", "gowork", "gosum" },      -- parsers to install

  servers = {                                             -- LSP servers
    gopls = { config = { settings = { gopls = { gofumpt = true } } } },
  },

  formatters = { "goimports", "gofumpt" },                -- conform.nvim, run in order
  formatter_opts = {},                                    -- optional conform overrides
  linters = { "golangcilint" },                          -- nvim-lint
  linter_opts = {},                                       -- optional nvim-lint overrides

  tools = { "gopls", "goimports", "gofumpt", "golangci-lint", "delve" }, -- Mason packages

  plugins = {},                                           -- extra lazy specs (optional)
  setup = nil,                                            -- function(bufnr) (optional)
  format_on_save = true,                                  -- false = never format this language
  semantic_tokens = true,                                 -- false = keep treesitter colours, ignore LSP's
}
```

Anything not set falls back to `lua/languages/_defaults.lua` (indent 2 spaces, format on save).
A language file missing `filetypes`, or with a wrong type, is skipped with an error message.
It doesn't crash startup.

## Override a language just for you

Don't edit the shipped file. Create `lua/user/languages/<name>.lua` with only the keys that change:

```lua
-- lua/user/languages/typescript.lua
return {
  formatters = { "biome" },     -- lists REPLACE the shipped list
  linters = {},                 -- {} turns linting off
  tools = { "typescript-language-server", "biome" },
  options = { tabstop = 4 },    -- tables MERGE: other options keep their values
}
```

A user file with a new name adds a new language. See doc 11.

## Where each key goes

| Key | Consumed by | Example value |
|---|---|---|
| `filetypes` | everything (matching key) | `{ "rust" }` |
| `requires` | `core/tools.lua`, `:checkhealth core` | `{ "go" }`, `{ "python3\|python" }` (any of) |
| `options` | FileType autocmd | `{ tabstop = 4 }` |
| `treesitter` | `plugins/treesitter.lua` | `{ "rust", "toml" }` |
| `servers` | `plugins/lsp.lua` | `{ rust_analyzer = { config = {...} } }` |
| `formatters` | `plugins/formatting.lua` (conform) | `{ "rustfmt" }` |
| `linters` | `plugins/linting.lua` (nvim-lint) | `{ "eslint_d" }` |
| `tools` | `core/tools.lua` (Mason, see doc 10) | `{ "rust-analyzer" }` |
| `formatter_opts` | `plugins/formatting.lua` | `{ sqlfluff = { args = {...} } }` (conform overrides) |
| `linter_opts` | `plugins/linting.lua` | `{ golangcilint = { ignore_exitcode = true } }` (nvim-lint overrides) |
| `plugins` | `config/lazy.lua` | `{ { "x/y", ft = {...} } }` |
| `setup` | FileType autocmd | `function(buf) ... end`, see *Custom setup per language* |
| `dap` | `plugins/dap.lua` | `function() ... end`, see *Debugging per language* |
| `format_on_save` | `plugins/formatting.lua` | `false`: never format this language on save (Markdown default) |
| `linter_conditions` | `plugins/linting.lua` | `{ eslint_d = function(buf) return ... end }` |
| `theme` | `core/themes.lua` | `"kanagawa-dragon"` (doc 05) |
| `highlights` | `core/themes.lua` | `{ Normal = { bg = "#111111" } }` (doc 05) |
| `health` | `core/health.lua` | `function(h) h.ok("...") end`, extra `:checkhealth core` checks |
| `lint_on` | `plugins/linting.lua` | `{ "save" }`: when linters run, any of `"open"`, `"save"`, `"insert_leave"` (default all; Go: save only) |
| `semantic_tokens` | `plugins/lsp.lua` | `false`: no LSP recolouring after the server has loaded (C# default) |

## Change a language's settings

Only edit that language's file. Examples:

```lua
-- Go: use 2-space tabs instead of 4
options = { tabstop = 2, shiftwidth = 2, expandtab = true },

-- TypeScript: turn off format on save
format_on_save = false,

-- Rust: add a clippy option to rust-analyzer
servers = {
  rust_analyzer = {
    config = { settings = { ["rust-analyzer"] = { check = { command = "clippy", extraArgs = { "--", "-W", "clippy::pedantic" } } } } },
  },
},
```

## Which languages are on

Every file in `lua/languages/` is an **available** built-in language. Which ones are **active**
is decided in one place, the `languages` table of the settings:

```lua
-- lua/core/settings.lua: the shipped, opinionated default
languages = {
  enabled = { "csharp", "go", "java", "lua", "rust", "sql", "typescript", "zig" },
  extra = {},
  disabled = {},
},
```

| I want to... | Where | How |
|---|---|---|
| Change the default set for **everyone** (maintainer) | `lua/core/settings.lua` | edit the `enabled` list |
| Turn on an available language for me | `lua/user/settings.lua` | `languages = { extra = { "python" } }` |
| Turn off a default language for me | `lua/user/settings.lua` | `languages = { disabled = { "java" } }` |
| Pick exactly my own set | `lua/user/settings.lua` | `languages = { enabled = { "go", "lua" } }` |
| Turn on every built-in language | `lua/user/settings.lua` | `languages = { enabled = "all" }` |
| Add a language that isn't built in | `lua/user/languages/<name>.lua` | active automatically (see below) |

Active = `enabled` + `extra` + your own new languages − `disabled`. A name that doesn't exist
is reported at startup and in `:checkhealth core`. Inactive languages cost nothing: no Mason
installs, no plugins, no servers, no parsers. `:LangStatus` lists active and available languages.

## Add a new language

**For everyone (built-in):**

1. Create `lua/languages/<name>.lua`, for example by copying `python.lua`, and edit it:

   ```lua
   return {
     filetypes = { "ruby" },
     requires = { "ruby", "gem" },          -- Mason installs ruby-lsp with gem
     options = { tabstop = 2, shiftwidth = 2, softtabstop = 2, expandtab = true },
     treesitter = { "ruby" },
     servers = { ruby_lsp = {} },
     formatters = { "rubocop" },
     linters = {},
     tools = { "ruby-lsp", "rubocop" },
   }
   ```

2. It's now **available**. To make it a default, add it to `languages.enabled` in
   `lua/core/settings.lua`. Otherwise users opt in with `languages.extra`.
3. Add a sample file extension for it in `tests/run.lua` (the test suite fails until you do,
   so no language ships untested), then run `tests/run.sh`.

**Just for you:** put the same file in `lua/user/languages/<name>.lua`. It's active automatically.

Then open a file of that language: its tools install (doc 10), and `:checkhealth core` shows
anything missing.

## Add a language server without a language file

Add the server to an existing language's `servers`, or create a language file with only the
server. Language files are the only place servers are declared.

## Servers whose command is a function

A few nvim-lspconfig servers (ts_ls, jsonls, yamlls) build their command in a function.
Add a `bin` hint so the config can tell whether the server is installed:

```lua
servers = { ts_ls = { bin = "typescript-language-server", config = { ... } } },
```

Servers are only enabled once their executable exists. Before that they're skipped, not
spawned and failing on every file. After Mason installs one, it starts in open buffers.

## Find the right names

| What | Where to look |
|---|---|
| LSP server name (for `servers`) | https://github.com/neovim/nvim-lspconfig/tree/master/lsp |
| Mason package name (for `tools`) | `:Mason` search, or https://mason-registry.dev |
| conform formatter name | `:help conform-formatters` or https://github.com/stevearc/conform.nvim |
| nvim-lint linter name | https://github.com/mfussenegger/nvim-lint#available-linters |
| treesitter parser name | `:TSInstall` completion, or https://github.com/nvim-treesitter/nvim-treesitter |

Check the status anytime with `:checkhealth vim.lsp`, `:ConformInfo`, and `:checkhealth`.

## Built-in languages

**On by default:**

| Language | LSP | Format | Lint | Extra |
|---|---|---|---|---|
| Go | gopls | goimports, gofumpt | golangci-lint | nvim-dap-go (debug) |
| Rust | rust-analyzer (clippy on save) | rustfmt | (LSP) | |
| Java | jdtls via nvim-jdtls | google-java-format | | JDK 17+ |
| C# | csharp-ls | csharpier | | .NET SDK |
| TypeScript / JavaScript | ts_ls | prettier | eslint_d | Node.js |
| Zig | zls | zig fmt | | zig on PATH |
| SQL | sqls | sqlfluff | sqlfluff | dialect set in `sql.lua` |
| Lua | lua_ls | stylua | | |

**Available, off by default** (enable with `languages.extra`):

| Language | LSP | Format | Lint | Requires |
|---|---|---|---|---|
| `python` | basedpyright | ruff (imports + format) | ruff | Python |
| `cpp` (C, C++) | clangd (+ clang-tidy) | clang-format | (LSP) | — (codelldb for debug) |
| `bash` | bash-language-server (+ shellcheck) | shfmt | (LSP) | Node.js |
| `json` | jsonls | prettier | | Node.js |
| `yaml` | yamlls (with SchemaStore) | prettier | | Node.js |
| `markdown` | marksman | prettier (manual: `<leader>lf`) | | Node.js |

### Notes

- **Java** does not use `lspconfig`. `setup()` starts jdtls per project through nvim-jdtls,
  because jdtls needs a separate workspace directory per project. The workspace name includes a
  hash of the project path, so two projects with the same folder name don't collide.
- **C#** finds the project root from the nearest `*.sln`/`*.slnx`, then `*.csproj`, then `.git`.
- **SQL dialect**: set it at the top of `lua/languages/sql.lua`. The default is `ansi`.
- **SQL database access** is not included. Add `tpope/vim-dadbod` with a plugin spec in
  `sql.lua` if you want to run queries from Neovim later.
- **JavaScript** shares `typescript.lua`. To split them, copy the file to `javascript.lua`
  and change `filetypes`.
- **Rust** formatting uses `rustfmt` from rustup, not Mason.
- **Zig** formatting uses `zig fmt` from the zig binary on PATH.

## Language-specific plugins

Put plugins a language needs in its `plugins` list. They load only on that language's
filetypes, so they cost nothing for other languages.

```lua
plugins = {
  { "mfussenegger/nvim-jdtls" },            -- auto-scoped to java filetype
  { "x/y", ft = { "java" }, opts = {} },    -- explicit trigger is also fine
},
```

## Run a linter only sometimes

`linter_conditions` maps a linter name to `function(bufnr) -> boolean`. The linter runs only
when the function returns true. Shipped examples:

```lua
-- typescript.lua: eslint_d only in projects with an ESLint config
linter_conditions = {
  eslint_d = function(buf)
    return vim.fs.root(buf, { "eslint.config.js", ".eslintrc.json" --[[ ... ]] }) ~= nil
  end,
},
-- go.lua: golangci-lint only when installed and inside a Go module
```

## Custom setup per language

Use `setup = function(buf) ... end` for anything the language needs when a buffer opens.
It runs only for that language. Errors are reported as a warning and do not break others.

```lua
setup = function(buf)
  vim.keymap.set("n", "<leader>lt", "<cmd>!go test ./...<cr>", { buffer = buf, desc = "Go: run tests" })
end,
```

## Debugging per language

Each language can register a debugger with an optional `dap` function. The shared keys
(`<leader>db` breakpoint, `<leader>dc` start, `<leader>do`/`di`/`dO` step) are in `plugins/dap.lua`.

| Language | Debugger (Mason package) | How to start |
|---|---|---|
| Go | Delve (`delve`), via `nvim-dap-go` | `<leader>dc`, choose **Debug** |
| Rust | `codelldb` | `<leader>dc`, runs `cargo build` in the background, then runs the binary it built (asks which one if there are several) |
| C# | `netcoredbg` | `<leader>dc`, runs `dotnet build` in the background, then runs the newest project's app host (`.exe`) if it has one, else its `.dll` (asks if none found). The working directory is the program's folder |
| Java | `java-debug-adapter` + `java-test` (via jdtls) | `<leader>dc`, pick the main class from the list |
| TypeScript / JavaScript / React | `js-debug-adapter` (VS Code's js-debug) | `<leader>dc`, then pick one: **Run npm script** (choose `dev`, `start`, ...; output in a terminal split), **Debug in Chrome / Edge** (start the dev server first; asks for the URL, default `http://localhost:5173`), **Run current file** (Node 22.18+ runs `.ts` directly), or **Attach to node process** |

A React app is usually debugged with two sessions: **Run npm script → dev** starts the dev
server (and debugs its Node side), then **Debug in Chrome** opens the app, and your
breakpoints in `.tsx` files work through the source maps. The project's `node_modules`
must come from an `npm install` on the same OS that runs Neovim. A `node_modules`
installed from WSL or Docker has no Windows `.cmd` launchers, so `npm run` fails on Windows.

To add a debugger for a new language, add a `dap` function to its file that sets
`dap.adapters.<name>` and `dap.configurations.<filetype>`, and list its Mason package in `tools`.

To build before launching without freezing the editor, use the helper in `lua/core/dap.lua`.
A failed build cancels the session:

```lua
program = require("core.dap").build_then({ "make", "debug" }, function(done)
  require("core.dap").ask_path("Program: ", vim.fn.getcwd() .. "/build/", done)
end),
```

## Troubleshooting

| Symptom | Check |
|---|---|
| No completions or diagnostics | `:checkhealth vim.lsp` shows the server attached? If not, is the tool installed in `:Mason`? |
| Formatter did nothing | `:ConformInfo` shows the formatter found? Run `:checkhealth conform` |
| Linter did nothing | `:lua print(vim.inspect(require('lint').linters_by_ft))` |
| Server starts but errors | Open the log path shown in `:checkhealth vim.lsp` |
| Language missing entirely | `:LangStatus`. Is it in `languages.enabled`/`extra`? Not in `disabled`? Validation errors show in `:checkhealth core` |
| Anything about tools | `:checkhealth core` checks each language's requirements, Mason tools and LSP binaries |
| Linter never runs | Check its `linter_conditions` (e.g. eslint_d needs an ESLint config, golangci-lint needs `go.mod`) |
