# 02 — Install and sync

## 1. Prerequisites

Install these once per machine. Only install the language toolchains you use.

### Required for Neovim itself

| Tool | Why | Install |
|------|-----|---------|
| Neovim **0.11+** | native LSP config API | https://github.com/neovim/neovim/releases |
| git | plugin install | your package manager |
| ripgrep (`rg`) | live grep in Telescope | `apt install ripgrep` / `brew install ripgrep` / `winget install BurntSushi.ripgrep.MSVC` |
| fd | fast file finding | `apt install fd-find` (binary is `fdfind`; symlink to `fd`) / `brew install fd` / `winget install sharkdp.fd` |
| make + C compiler | telescope-fzf-native, treesitter parsers | `build-essential` (Linux/WSL), Xcode CLT (macOS), MSYS2 gcc/clang, `winget install zig.zig`, or MSVC (Windows): any of `cc`, `gcc`, `clang`, `zig`, `cl` |
| tree-sitter CLI | compiles treesitter parsers | `npm i -g tree-sitter-cli` or `cargo install tree-sitter-cli` |
| Node.js + npm | many LSPs and formatters | https://nodejs.org |
| Nerd Font | icons in explorer and statusline | https://www.nerdfonts.com (set it in your terminal) |
| clipboard tool (Linux/WSL) | `clipboard=unnamedplus` | `wl-clipboard` (Wayland) or `xclip` (X11) |

### Per language (install only what you need)

| Language | Toolchain | Notes |
|---|---|---|
| Go | https://go.dev/dl | Mason installs gopls, gofumpt, goimports, golangci-lint, delve |
| Rust | https://rustup.rs | rustfmt comes with rustup; rust-analyzer comes from Mason. **Windows:** rustup's default `msvc` toolchain needs the Visual Studio C++ build tools to link. To avoid Visual Studio, use the GNU toolchain, which ships its own linker: `rustup default stable-x86_64-pc-windows-gnu` |
| Java | JDK 17+ (set `JAVA_HOME`) | jdtls needs a JDK; Mason installs jdtls |
| C# | .NET SDK | https://dotnet.microsoft.com/download; csharp-ls and csharpier come from Mason |
| TypeScript / JavaScript | Node.js | prettier and eslint_d come from Mason |
| Zig | zig binary on PATH | zls must match your zig version |
| SQL | none | sqls and sqlfluff come from Mason (needs Python for sqlfluff if Mason uses pip) |
| Lua | none | lua-language-server and stylua come from Mason |

### Windows notes

- Run Neovim inside **WSL** for the smoothest experience. The config path is `~/.config/nvim`.
- If you run native Windows Neovim, the config path is `%LOCALAPPDATA%\nvim`.
  Use `git clone` into that path. `make` needs MSYS2 or the `make` package from winget.
- Native Windows Neovim only sees the **Windows** PATH, even when started from WSL. Node.js,
  gzip/tar (Git for Windows ships both), and language toolchains must be installed on Windows,
  or Mason can't install language tools. `:checkhealth core` shows exactly what's missing.

## 2. Clone the config

Linux, macOS, WSL:

```bash
git clone <your-repo-url> ~/.config/nvim
```

Windows (PowerShell):

```powershell
git clone <your-repo-url> $env:LOCALAPPDATA\nvim
```

If the folder already exists, move it aside first: `mv ~/.config/nvim ~/.config/nvim.bak`.

## 3. First start

```bash
nvim
```

lazy.nvim installs itself, then installs all plugins. Wait for the progress window to finish.
Then run:

```vim
:checkhealth core   " everything this config needs, per language, with fixes
```

Language tools (LSP servers, formatters, ...) are **not** installed up front. Each language's
tools install the first time you open one of its files, and the server starts when the install
finishes (doc 10). To install everything now instead, run `:LangInstall`.

Only want some languages? Pick them before the first file opens (doc 04):

```lua
-- lua/user/settings.lua  (:UserConfig)
return { languages = { enabled = { "go", "lua", "typescript" } } }
```

## 4. Sync a machine that already has the config

```bash
cd ~/.config/nvim
git pull
nvim --headless "+Lazy! sync" +qa    # install plugins at the versions in lazy-lock.json
```

Because `lazy-lock.json` is committed, every machine gets identical plugin versions.

## 5. Personal and machine-specific settings

```vim
:UserConfig         " creates lua/user/settings.lua from examples/user/ and opens it
```

Everything in `lua/user/` is gitignored, so it never conflicts with `git pull`. Use it for your
theme, options, and extra plugins, or to disable heavy languages on a slow laptop:

```lua
-- lua/user/settings.lua
return {
  languages = { disabled = { "java", "csharp" } },
}
```

All the options are in doc 11.

## 6. Verify the setup

```vim
:LangStatus         " lists enabled languages, filetypes, and servers
:checkhealth        " should show OK for most items
```

Open a file of each language and run `:checkhealth vim.lsp`. Under "Active Clients" the server should be listed.
