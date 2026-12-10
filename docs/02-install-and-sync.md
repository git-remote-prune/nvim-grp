# 02 — Install and sync

## Quick install (recommended)

The install script finds Neovim (also one that isn't on PATH yet, such as the release
archive unpacked to `/opt`, and offers to add it to PATH), backs up an existing Neovim
setup, clones the config to the right folder, tells you which prerequisites are missing (with the command to install them),
and installs the plugins.

Linux, macOS, WSL:

```bash
curl -fsSL https://raw.githubusercontent.com/git-remote-prune/nvim-grp/main/scripts/install.sh | bash
# add  -s -- --install-deps  after `bash` to also install missing prerequisites (uses sudo)
```

Windows (PowerShell):

```powershell
irm https://raw.githubusercontent.com/git-remote-prune/nvim-grp/main/scripts/install.ps1 | iex
```

From a clone: `bash scripts/install.sh --help` or `Get-Help scripts\install.ps1 -Detailed`.
Options: `--install-deps` / `-InstallDeps`, `--yes` / `-Yes` (don't ask: back up an
existing config, add Neovim to PATH), `--repo` / `-Repo` (your fork), `--no-plugins` / `-NoPlugins`.

Then start `nvim`. The first start builds the syntax highlighting parsers (about a minute),
and language tools install the first time you open a file of that language. Run
`:checkhealth core` if something doesn't work.

Prefer to do it by hand, or already have a Neovim config? Read on.

## 1. Prerequisites

Install these once per machine. Only install the language toolchains you use.

### Required for Neovim itself

| Tool | Why | Install |
|------|-----|---------|
| Neovim **0.11+** | native LSP config API | https://neovim.io/doc/install/ (release archive: add its `bin` folder to PATH; the install script offers to) |
| git | plugin install | your package manager |
| ripgrep (`rg`) | live grep in Telescope | `apt install ripgrep` / `brew install ripgrep` / `winget install BurntSushi.ripgrep.MSVC` |
| fd | fast file finding | `apt install fd-find` (binary is `fdfind`; symlink to `fd`) / `brew install fd` / `winget install sharkdp.fd` |
| C compiler | builds the treesitter parsers (syntax highlighting) | Linux/WSL: `build-essential` (apt) or `gcc`. macOS: `xcode-select --install`. Windows: gcc, no Visual Studio needed: `winget install BrechtSanders.WinLibs.POSIX.UCRT` (or MSYS2) |
| make | builds telescope-fzf-native (optional, faster sorting) | comes with `build-essential` / Xcode tools / WinLibs or MSYS2 |
| tree-sitter CLI | builds the treesitter parsers | **installed automatically** with Mason on first start when it's missing. To use your own: your package manager, `cargo install tree-sitter-cli`, or the [release binary](https://github.com/tree-sitter/tree-sitter/releases) (nvim-treesitter advises against the npm package) |
| unzip, curl, tar, gzip | Mason downloads and unpacks language tools | Linux/WSL: `apt install unzip curl` (tar/gzip are preinstalled). Windows: built in (PowerShell, tar) |
| Node.js + npm | many LSPs and formatters | https://nodejs.org |
| Nerd Font | icons in explorer and statusline | https://www.nerdfonts.com (set it in your terminal) |
| clipboard tool (Linux/WSL) | `clipboard=unnamedplus` | `wl-clipboard` (Wayland) or `xclip` (X11) |

### Per language (install only what you need)

| Language | Toolchain | Notes |
|---|---|---|
| Go | https://go.dev/dl | Mason installs gopls, gofumpt, goimports, golangci-lint, delve |
| Rust | https://rustup.rs | rustfmt comes with rustup; rust-analyzer and codelldb (debugger) come from Mason. **Windows:** rustup's default `msvc` toolchain needs the Visual Studio C++ build tools to link. To avoid Visual Studio, use the GNU toolchain, which ships its own linker: `rustup default stable-x86_64-pc-windows-gnu` |
| Java | JDK 17+ (set `JAVA_HOME`) | jdtls needs a JDK; Mason installs jdtls, google-java-format, java-debug-adapter, java-test |
| C# | .NET SDK | https://dotnet.microsoft.com/download; csharp-ls, csharpier and netcoredbg (debugger) come from Mason |
| TypeScript / JavaScript | Node.js | typescript-language-server, prettier, eslint_d and js-debug-adapter come from Mason |
| Zig | zig binary on PATH | zls must match your zig version |
| SQL | Python 3 | sqls and sqlfluff come from Mason (sqlfluff is a Python package) |
| Lua | none | lua-language-server and stylua come from Mason |

### Why the tree-sitter CLI and a C compiler?

Syntax highlighting comes from treesitter parsers, and this config uses nvim-treesitter's
`main` branch, which compiles each parser on your machine with the `tree-sitter` CLI and a
C compiler. This applies to everyone, not only to some setups. Without them there is
**no syntax highlighting**, and nothing else looks broken, so it's easy to miss.

- The **CLI** installs itself: when it's missing, the config installs it with Mason on
  first start, then builds the parsers. Files you already have open get highlighted as
  soon as their parser is ready.
- The **C compiler** can't be installed for you. `:checkhealth core` reports it, and a
  message appears at startup when none is found.
- On **Windows** the official tree-sitter CLI would use Visual Studio's `cl.exe`; when that
  isn't installed, the config sets `CC` to gcc (or clang), so gcc from WinLibs or MSYS2 is
  enough.

### WSL notes

- **Keep projects in the WSL filesystem** (`~/src/...`), not on a Windows drive
  (`/mnt/c`, `/mnt/d`). Linux tools reach Windows drives through a slow bridge: on the
  kubernetes repo, `git status` takes 2.7 s from Windows but 32 s from WSL on `/mnt/d`,
  and gopls, grep and file search slow down the same way. On a Windows drive the file
  explorer turns its git status off and says so. Clone again inside WSL, or open those
  projects with the Windows Neovim instead.
- **Don't use one checkout from both Windows git and WSL git.** They record file details
  differently, so each one re-reads every file after the other ran (278 s for the first
  `git status` on kubernetes).
- WSL adds the whole Windows PATH to Linux's PATH. The config skips those `/mnt/` folders
  when it looks for tools (a lookup of a missing tool through them costs ~100 ms). To
  drop them for everything, set `appendWindowsPath = false` under `[interop]` in
  `/etc/wsl.conf`, then add back what you need (e.g. the folder with `win32yank.exe`).

### Windows notes

- Run Neovim inside **WSL** for the smoothest experience. The config path is `~/.config/nvim`.
- If you run native Windows Neovim, the config path is `%LOCALAPPDATA%\nvim`.
  Use `git clone` into that path. `make` needs MSYS2 or the `make` package from winget.
- Native Windows Neovim only sees the **Windows** PATH, even when started from WSL. Node.js,
  gzip/tar (Git for Windows ships both), and language toolchains must be installed on Windows,
  or Mason can't install language tools. `:checkhealth core` shows exactly what's missing.

## 2. Clone the config (manual install)

The repo must **be** the config folder: `init.lua` goes directly in `~/.config/nvim/`,
not in a subfolder. Cloning into an existing `~/.config/nvim` creates
`~/.config/nvim/nvim-grp/` (or similar), which Neovim never reads. The config then simply
doesn't load: Space does nothing and there's no highlighting.

Linux, macOS, WSL:

```bash
git clone https://github.com/git-remote-prune/nvim-grp.git ~/.config/nvim
```

Windows (PowerShell):

```powershell
git clone https://github.com/git-remote-prune/nvim-grp.git $env:LOCALAPPDATA\nvim
```

### Coming from another Neovim config

Move the old config **and its data** aside first. The data folders hold the old setup's
plugins, Mason tools and parsers, which can clash with this config's versions. Nothing is
deleted, so you can switch back by moving the folders back.

Linux, macOS, WSL:

```bash
for d in ~/.config/nvim ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim; do
  [ -e "$d" ] && mv "$d" "$d.bak"
done
```

Windows (PowerShell):

```powershell
foreach ($d in "$env:LOCALAPPDATA\nvim", "$env:LOCALAPPDATA\nvim-data") {
  if (Test-Path $d) { Move-Item $d "$d.bak" }
}
```

To try this config without touching your current one, use `NVIM_APPNAME`. Neovim then
uses `~/.config/nvim-grp` and its own data folders:

```bash
git clone https://github.com/git-remote-prune/nvim-grp.git ~/.config/nvim-grp
NVIM_APPNAME=nvim-grp nvim
```

## 3. First start

```bash
nvim
```

lazy.nvim installs itself, then installs all plugins. Wait for the progress window to finish.
The syntax highlighting parsers build in the background (about a minute, plus the
tree-sitter CLI if it's missing). Then run:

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
nvim --headless "+Lazy! restore" +qa    # install plugins at the versions in lazy-lock.json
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

If pressing Space shows no key menu, the config isn't loaded at all. Check that
`~/.config/nvim/init.lua` (Windows: `%LOCALAPPDATA%\nvim\init.lua`) is this repo's file,
not a nested clone or an old config (section 2).

```vim
:LangStatus         " lists enabled languages, filetypes, and servers
:checkhealth        " should show OK for most items
```

Open a file of each language and run `:checkhealth vim.lsp`. Under "Active Clients" the server should be listed.
