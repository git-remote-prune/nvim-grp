# 07 — Maintenance and git workflow

## Day-to-day

| Task | Command |
|---|---|
| Update all plugins | `:Lazy update` |
| Update to the lockfile versions (after pulling) | `:Lazy restore` |
| Install missing plugins | `:Lazy sync` |
| Remove unused plugins | `:Lazy clean` |
| Update language tools | `:MasonUpdate`, then `:Mason` to update packages |
| Check health | `:checkhealth` |
| See plugin status and errors | `:Lazy` |
| See Neovim errors | `:messages` |

## Git workflow

Commit these:

- everything in the repo
- `lazy-lock.json` (the plugin version pins, so every machine matches)

Never commit:

- `lua/user/` (your personal layer, already in `.gitignore`; see doc 11 to version it separately)
- anything in `~/.local/share/nvim` or `~/.cache/nvim` (not in the repo anyway)

### Typical flow

```bash
# on the machine where you changed something
cd ~/.config/nvim
git add -A && git commit -m "add python language"
git push

# on other machines
cd ~/.config/nvim
git pull
nvim --headless "+Lazy! restore" +qa     # match the lockfile versions
```

### Updating plugins on purpose

```bash
nvim   # then :Lazy update, test, and quit
git diff lazy-lock.json                  # review what changed
git add lazy-lock.json && git commit -m "update plugins"
```

Keep the lockfile change in its own commit, so you can roll it back easily.

### Roll back a bad plugin update

```bash
git checkout HEAD~1 -- lazy-lock.json   # previous pins
nvim --headless "+Lazy! restore" +qa
```

Or in Neovim: `:Lazy restore` after restoring the old `lazy-lock.json`.

## Before you push

```bash
tests/run.sh        # headless test suite; CI runs the same on Linux, macOS, Windows
stylua .            # format (CI checks it)
```

Releases, CI, and the weekly plugin-update PR are described in doc 12.

## Troubleshooting

### A plugin errors on start

1. Run `:messages` to read the error.
2. Run `:Lazy` and open the plugin (`<enter>`) for its log.
3. Temporarily disable it: `enabled = false` in its spec.
4. If it's a plugin you just added, delete its file and restart.

### Something broke after an update

1. Roll back the lockfile (see above).
2. Find the culprit by disabling plugins one at a time with `enabled = false`.
3. When you find it, pin it in `lazy-lock.json` or report the bug upstream.

### LSP not starting

Run `:checkhealth core` first. It checks requirements, Mason tools, and the binary each server uses.

```vim
:checkhealth vim.lsp   " is the server attached? Is its binary found? Shows the log path too
:Mason         " is the package installed?
```

### Formatter or linter not working

```vim
:ConformInfo   " formatter found for this filetype?
:checkhealth conform
:checkhealth lint
```

### Treesitter highlighting missing

```vim
:TSInstall <language>     " install a parser manually
:checkhealth nvim-treesitter
```

Parser compilation needs the `tree-sitter` CLI and a C compiler.

### Slow startup

```vim
:Lazy profile     " startup time per plugin
```

Move a plugin to a lazier trigger (see doc 03). Languages you don't use can be disabled
with `languages.disabled` in `lua/user/settings.lua` (see doc 11).

### Clean reinstall

```bash
rm -rf ~/.local/share/nvim ~/.local/state/nvim ~/.cache/nvim   # Linux/macOS/WSL
nvim   # reinstalls everything from lazy-lock.json and Mason
```

Windows: delete the `%LOCALAPPDATA%\nvim-data` folder, then restart.

## Upgrading Neovim

- Read the release notes. Breaking changes are rare but happen.
- Run `:checkhealth` after upgrading.
- This config targets Neovim 0.11+. Older versions do not have `vim.lsp.config`.
