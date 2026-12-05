# Changelog

All notable changes to this config. Format: [Keep a Changelog](https://keepachangelog.com),
versioning: see [docs/12-development.md](docs/12-development.md#releases-releaseyml).

## [Unreleased]

## [0.1.0] - 2026-12-05

First release.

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
