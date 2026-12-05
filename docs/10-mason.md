# 10 — Mason (tool installer)

**Mason installs the external tools Neovim uses**: language servers, formatters, linters, and debuggers.
Plugins are a separate job, handled by lazy.nvim.

## How it works here

1. Each `lua/languages/<lang>.lua` lists its tools in `tools = { ... }` and the executables
   Mason needs to install them in `requires = { ... }` (e.g. `go` for gopls, `npm` for prettier).
2. `lua/core/tools.lua` installs them according to `tools.auto_install` in your settings:

   | Value | Installs |
   |---|---|
   | `"on_use"` (default) | a language's tools the first time you open one of its files |
   | `"startup"` | every active language's tools shortly after startup |
   | `false` | nothing; use `:LangInstall` or `:Mason` |

3. If a requirement is missing (say `npm` isn't on PATH), nothing is attempted. You get one
   message naming what's missing instead of silent failures.
4. When an install finishes, the language server starts in your open buffers. No restart needed.
5. Tools go to Mason's own folder (`~/.local/share/nvim/mason/bin`, or `%LOCALAPPDATA%\nvim-data\mason\bin`
   on Windows), which Mason puts first on Neovim's PATH.

## Commands

| Command | Does |
|---|---|
| `:LangInstall [lang…\|all]` | Install the tools of languages (default: all active), retrying failures |
| `:checkhealth core` | Per language: requirements, missing tools, which binary each server uses (`<leader>ch`) |
| `:Mason` | Open the UI: see, install, update, or remove tools (`<leader>lM`) |
| `:MasonInstall <pkg>` | Install one package |
| `:MasonUninstall <pkg>` | Remove one package |
| `:MasonUpdate` | Update Mason's package registry |

## When something fails

Start with `:checkhealth core`. It names the problem for each language. Then:

- **"not found on PATH" for a requirement**: install that toolchain, restart Neovim, run `:LangInstall <lang>`.
- **Mason install failed**: `:MasonLog` has the real error. Usually a missing download/unpack tool,
  see the "Mason (installer prerequisites)" section of `:checkhealth core`.
- **Server "from PATH, not Mason"**: another copy is found first. Usually fine (e.g. your own gopls).
  While Mason is still going to install a server, a same-named binary on PATH is **not** started.
  The server waits for Mason's copy, so broken placeholders like rustup's `rust-analyzer` shim
  never run. With `tools.auto_install = false`, PATH binaries are used as they are. A shim that
  can't run is flagged as an error by `:checkhealth core`.

### Windows: native Neovim vs. WSL

Native Windows Neovim (`nvim.exe`) uses the **Windows** PATH, even when started from a WSL shell.
Tools installed inside WSL (`npm`, `gzip`, ...) are invisible to it. For native Windows Neovim, install
on Windows: Node.js (`winget install OpenJS.NodeJS.LTS`), Git for Windows (includes `gzip`, `tar`),
and the language toolchains. Or run Linux Neovim inside WSL, which uses WSL's tools.

## Footnote: why Mason, and the alternatives

**Why Mason:** it's the most widely used Neovim tool installer, so most problems already have fixes online.
It installs the same tool the same way on Windows, macOS, and Linux, and it fits our per-language `tools` lists.

**Trade-off:** Mason installs the latest version of each tool and doesn't pin them. Plugin versions are pinned
in `lazy-lock.json`, but tool versions can differ between machines.

**Alternatives:**
- **Install tools with your system package managers** (`winget`, `brew`, `apt`, `npm -g`, `cargo`, `go install`).
  Simple, but you maintain per-OS install steps yourself.
- **Nix / home-manager:** fully pinned, identical tools on every machine. Strongest reproducibility, steepest learning curve.
- **Per-plugin installers** (such as `rustaceanvim` using rustup): useful for one language, not a general solution.
