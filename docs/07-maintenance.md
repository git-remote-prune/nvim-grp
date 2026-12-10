# 07 — Maintenance and git workflow

## Day-to-day

| Task | Command |
|---|---|
| Update all plugins | `:Lazy update` |
| Update to the lockfile versions (after pulling) | `:Lazy restore` |
| Install missing plugins | `:Lazy install` (`:Lazy sync` also updates them all) |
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

### Updating this config

Your `lua/user/` folder is not touched by an update (doc 11).

```bash
cd ~/.config/nvim            # Windows: %LOCALAPPDATA%\nvim
git pull
nvim --headless "+Lazy! restore" +qa     # plugins at the versions this release pins
```

Then:

1. Read the new entries in `CHANGELOG.md`. Entries marked **BREAKING** say what to change in
   `lua/user/`. A major version (2.x -> 3.0) always has one.
2. Restart Neovim (a Neovim left running keeps the old code loaded and can show errors such
   as `attempt to call field '...' (a nil value)` until restarted), then run `:checkhealth core`. Renamed settings and language keys still work
   but are reported there with their new name; rename them when you can.
3. Something wrong? Go back to the previous version while you look into it:

   ```bash
   git log --oneline -5          # or: git tag  (releases are tagged vX.Y.Z)
   git checkout <previous commit or tag>
   nvim --headless "+Lazy! restore" +qa
   ```

   `git checkout main && git pull` returns to the latest version.

If you keep your own fork, `git pull --rebase upstream main` (or a merge) brings in the update.
Conflicts only happen in shipped files you changed yourself; personal changes in `lua/user/`
never conflict.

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

1. Run `:checkhealth core`: it reports settings and language keys that were renamed or no
   longer exist. Check `CHANGELOG.md` for **BREAKING** entries.
2. Roll back the lockfile (see above).
3. Find the culprit by disabling plugins one at a time with `enabled = false`.
4. When you find it, pin it in `lazy-lock.json` or report the bug upstream.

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
:lua print(vim.inspect(require('lint').linters_by_ft))   " linters per filetype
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
