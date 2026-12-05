# Neovim config

Opinionated, modular Neovim configuration written in Lua. Every concern has its own file,
so adding a plugin, language, theme, or macro never means editing unrelated code. Every
default can be changed from your own gitignored `lua/user/` folder, so updates never conflict.

[![CI](../../actions/workflows/ci.yml/badge.svg)](../../actions/workflows/ci.yml)

Languages on by default: **Go, Rust, Java, C#, TypeScript/JavaScript, Zig, SQL, Lua**.
Built in, one line to enable: **Python, C/C++, Bash, JSON, YAML, Markdown**.
Language tools install the first time you open a file of that language.

## Quick start

```bash
git clone <your-repo-url> ~/.config/nvim   # Windows: %LOCALAPPDATA%\nvim
nvim                                       # first start installs plugins
```

Then read **[docs/02-install-and-sync.md](docs/02-install-and-sync.md)** for prerequisites.

## Make it yours

```vim
:UserConfig     " creates and opens lua/user/settings.lua
```

```lua
return {
  theme = { name = "catppuccin", variant = "macchiato", per_language = { rust = "kanagawa-dragon" } },
  options = { relativenumber = false },
  languages = { extra = { "python" }, disabled = { "java" } },
}
```

Something not working? `:checkhealth core` checks every requirement per language and says how to fix it.

Override a language, add plugins, or turn shipped ones off from `lua/user/` too:
**[docs/11-customizing.md](docs/11-customizing.md)**.

## Documentation

| Doc | Read it when |
|-----|--------------|
| [01 Overview](docs/01-overview.md) | You want to understand the structure |
| [02 Install and sync](docs/02-install-and-sync.md) | Setting up a new machine |
| [03 Adding plugins](docs/03-adding-plugins.md) | Adding or removing a plugin |
| [04 Languages, LSP, formatters, linters](docs/04-languages.md) | Adding a language or changing its tools |
| [05 Themes](docs/05-themes.md) | Changing the theme, per-language themes |
| [06 Keymaps, commands, macros](docs/06-keymaps-commands-macros.md) | Custom shortcuts and saved macros |
| [07 Maintenance](docs/07-maintenance.md) | Updating, troubleshooting, git workflow |
| [08 Keybinding reference](docs/08-keybinding-reference.md) | Looking up a key |
| [09 Lua cheatsheet](docs/09-lua-cheatsheet.md) | Writing or changing Lua in this config |
| [10 Mason](docs/10-mason.md) | Installing or troubleshooting language tools |
| [11 Customizing](docs/11-customizing.md) | Personal settings, overrides, extra plugins (`lua/user/`) |
| [12 Development](docs/12-development.md) | Tests, CI, releases, plugin updates |
