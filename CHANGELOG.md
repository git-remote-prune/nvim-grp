# Changelog

All notable changes to this config. Format: [Keep a Changelog](https://keepachangelog.com),
versioning: see [docs/12-development.md](docs/12-development.md#releases-releaseyml).
Changes that need you to edit `lua/user/` are marked **BREAKING** and say what to change
(the stable interface is listed in [docs/11-customizing.md](docs/11-customizing.md)).

## [Unreleased]

### Added

- MIT license (`LICENSE`).

### Fixed

- `install.ps1 -?` ran the installer instead of showing its help (docs/02 suggested it).
  The options are now PowerShell help: `Get-Help scripts\install.ps1 -Detailed`.
- Docs: adding a plugin (docs/03) and installing missing ones (docs/07) used `:Lazy sync`,
  which also updates every other plugin past `lazy-lock.json`; now `:Lazy install`.
  docs/07 no longer suggests `:checkhealth lint` (nvim-lint has none). docs/02 lists every
  tool Mason installs per language and that SQL needs Python; docs/04 lists every language
  key; the README, docs/01 and docs/02 describe the install scripts as they are now.

## [0.2.0] - 2026-12-10

### Added

- docs/11: *What stays stable*, the user layer's public interface (settings keys, language
  and theme file keys, commands, keys) and what is internal (e.g. `core.util`).
- Renamed settings and language keys keep working for at least one release, with a warning
  at startup and in `:checkhealth core` (`renamed` tables in `core/settings.lua` and
  `languages/init.lua`).
- Unknown keys in language files (`lua/user/languages/*.lua`) are reported as typos, like
  unknown settings already were.
- Tests: the `examples/user/` templates must stay valid against the current interface, and
  shipped language files may use only documented keys.
- docs/00: first steps, a guided first session. docs/07: *Updating this config*.

- Language key `lint_on`: which events run the linters (`"open"`, `"save"`,
  `"insert_leave"`; default all). Go lints on save only, because golangci-lint
  type-checks the whole package (minutes on very large repos) and gopls already reports
  errors as you type.
- `core.util.exepath` / `executable`: cached program lookups. In WSL they skip the Windows
  PATH folders under `/mnt/`, where a missing tool costs ~100 ms per lookup.
- docs/02: WSL notes (keep projects in the WSL filesystem; don't share a checkout between
  Windows git and WSL git; Windows PATH in WSL).

- Install scripts `scripts/install.sh` (Linux, macOS, WSL) and `scripts/install.ps1`
  (Windows). They back up an existing Neovim setup, clone the config, list missing
  prerequisites with the install command (`--install-deps` runs it), and install the
  plugins.
- The tree-sitter CLI is installed with Mason when it's missing, then the parsers. Open
  buffers get highlighting when their parser is ready, without a restart. On Windows
  without Visual Studio, `CC` is set to gcc or clang so the official CLI can compile.
- docs/02: quick install, why the tree-sitter CLI and a C compiler are needed, switching
  from another config, trying the config with `NVIM_APPNAME`.

- TypeScript / JavaScript / React debugging with `js-debug-adapter`. It can run an npm
  script (e.g. `dev`), debug the app in Chrome or Edge, run the current file with Node, or
  attach to a Node process. Shared helper `core.dap.prompt` asks for a configuration
  value when a session starts.

- Language key `health`: a function that adds checks to `:checkhealth core`. Rust uses it
  on Windows to report an MSVC toolchain whose C++ build tools (linker) are missing. Its
  advice recommends the GNU toolchain, which doesn't need Visual Studio.
- Rust debugging runs the binary that `cargo build` produced. It asks only when the
  workspace builds several binaries, and asks for a path only when it finds none.

- Language key `semantic_tokens` (default `true`). Set it to `false` to keep the treesitter
  colours and ignore the LSP server's semantic highlighting.
- CI runs both install scripts end to end on Linux, macOS and Windows, with Neovim
  unpacked outside PATH.

### Changed

- Completion keys now match docs/08: `Enter` accepts (`Ctrl+y` still works) and
  `Tab` / `Shift+Tab` move through the list when it's open, else between snippet fields.
  Before, `Enter` inserted a new line and `Tab` didn't select.

### Fixed

- Install scripts: Neovim installed but not on PATH (e.g. the release tarball unpacked to
  `/opt`, or installed with winget after the terminal was opened) was reported as missing.
  They now look in the usual install folders, use what they find, and offer to add it to
  PATH (`~/.bashrc`, `~/.zshrc`, fish config, or the Windows user PATH; `--yes` / `-Yes`
  adds it without asking). An older nvim on PATH no longer hides a newer one.
- `install.ps1` on Windows PowerShell 5.1: the plugin install step, and a config folder
  that is a git repo without an `origin` remote, could stop the script with an error.
- Install scripts without a terminal to ask on: the backup prompt now says to rerun with
  `--yes` / `-Yes` instead of failing with an error. `install.sh --help` no longer prints
  a line of code.
- WSL, large repos on a Windows drive: opening a file and the explorer took seconds.
  - Tool lookups searched ~60 Windows PATH folders, ~100 ms each per missing tool.
  - The explorer started overlapping 30 s+ `git status --ignored` scans. On Windows
    drives its git status and file watcher are now off, with a one-time message.
  - golangci-lint ran on open and on every insert-mode exit.
  - nvim-lint's golangcilint definition ran blocking commands while the lint plugin
    loaded. Overridden linters now load on first use.
  First file open on kubernetes: 1.1 s -> 0.4 s; later opens ~50 ms.
- `:checkhealth core` crashed partway through when an LSP's `--version` check timed out
  (seen with macOS's `/usr/bin/clangd` wrapper), so every later section was missing.
  Command results are now checked before use, in the Rust health check too.
- Tests: the `:checkhealth` test waits for the report, because Neovim 0.13 (nightly)
  runs health checks in the background.
- Fresh install: lazy.nvim was cloned at its newest commit instead of the one in
  `lazy-lock.json`, which then rewrote the lock file and left a local change in the clone.
- Fresh install: parsers built during the first session were invisible until a restart,
  because `<data>/site` didn't exist when Neovim started.
- docs/02: syncing a machine used `Lazy! sync`, which updates plugins past
  `lazy-lock.json`. It's now `Lazy! restore`.
- Windows: debug adapters that nvim-dap connects to over a port (js-debug, codelldb) kept
  running after the session or Neovim ended. They are no longer started detached, and
  codelldb runs from its real `.exe` instead of Mason's `.cmd` wrapper. The shared
  helpers are `core.dap.server_adapter` and `core.dap.codelldb`.
- Debug builds that fail now show only the compiler's error output in the notification.
- Go debugging on Windows: nvim-dap-go now runs Mason's `dlv.exe` directly. Before, a bare
  `dlv` skipped Mason's `.cmd` wrapper and ran any older `dlv.exe` on PATH (for example
  from `go install`), which may not support the installed Go version.
- Go: opening a `.go` file raised "Linter with name `golangci_lint` not available".
  The nvim-lint name is `golangcilint`. Its "code doesn't compile" exit code (7) is now
  ignored, because gopls already reports those errors. An unknown linter name now gives a
  warning instead of an error, and a test checks every linter and formatter name.
- Treesitter: a parser whose query files had gone missing produced no highlighting, and
  nvim-treesitter never reinstalled them. These are now reinstalled at startup, and
  `:checkhealth core` reports a parser that has no highlight queries.
- C#: highlighting no longer changes colour several seconds after opening a file. csharp-ls
  sent its semantic highlights only once the whole solution had loaded. C# now uses
  `semantic_tokens = false`.
- C# debugging: launch the project's app host (`.exe`) instead of `dotnet <project>.dll`.
  Running the `.dll` failed for self-contained apps (WinUI, or any project with a
  `RuntimeIdentifier`). The working directory is now the program's folder.

## 0.1.0 - 2026-12-05

First release (not tagged; tagged releases start at 0.2.0).

### Added

- **User layer** `lua/user/` (gitignored): `settings.lua`, `init.lua`, and `languages/`,
  `plugins/`, `themes/` overrides. `:UserConfig` creates it from `examples/user/`.
- **Settings** with defaults in `lua/core/settings.lua`. Unknown keys and wrong types are reported.
- **Language selection**: `languages.enabled` (the defaults, or `"all"`), `extra`, `disabled`.
- **New built-in languages**, off by default: Python, C/C++, Bash, JSON, YAML, Markdown.
- **Themes registry** `lua/themes/` (tokyonight, catppuccin, kanagawa) with variants, per-theme
  options, per-language themes, per-window language highlights, `:Theme`, `:ThemeFollowToggle`.
- **On-demand tool install**: a language's Mason tools install when you first open one of its
  files (`tools.auto_install`). Missing requirements (go, npm, ...) are reported by name.
  Servers start after install without a restart. `:LangInstall`.
- **`:checkhealth core`** (`:ConfigHealth`): requirements, Mason prerequisites, missing tools,
  and the binary each LSP server uses (flags broken rustup shims).
- `linter_conditions` and `requires` language fields, and a `bin` hint for servers.
- Headless test suite (`tests/run.sh`), CI on Linux/macOS/Windows, release workflow, weekly
  plugin-update PR, Dependabot.

### Changed

- **BREAKING:** LSP references/implementations moved from `gr`/`gi` to `grr`/`gri`, matching
  Neovim 0.11+ defaults (a bare `gr` delayed every built-in `gr*` key).
- **BREAKING:** `lua/config/local.lua` and `vim.g.disabled_languages` are replaced by
  `lua/user/settings.lua` → `languages.disabled`. The `enabled` field in language files is gone.
- Rust and C# debug launches build in the background instead of freezing the editor.
  A failed build cancels the session.
- Language servers are enabled only once installed, instead of failing to spawn on every file.
- Linters that aren't installed are skipped instead of erroring.

### Fixed

- C# project root detection (`*.sln`/`*.csproj` globs never matched).
- Go files froze Neovim: golangci-lint now runs only when installed and inside a Go module.
- eslint_d errors in projects without an ESLint config.
- jdtls workspace collisions between projects with the same folder name.
- Catppuccin picking the wrong flavour after switching from a light theme.

[Unreleased]: https://github.com/git-remote-prune/nvim-grp/compare/v0.2.0...HEAD
[0.2.0]: https://github.com/git-remote-prune/nvim-grp/releases/tag/v0.2.0
