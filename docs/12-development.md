# 12 — Development: tests, CI, releases

## Run the tests

```bash
tests/run.sh                 # uses `nvim` on PATH
NVIM=nvim.exe tests/run.sh   # e.g. Windows Neovim from WSL
```

The suite runs Neovim headless against this checkout, with the user layer pointed at
`tests/fixtures/fixture_user/` instead of your `lua/user/`, so it never touches your settings.
Results are printed and written to `tests/last-run.log`. The exit code is non-zero on failure,
and on a hang (4-minute watchdog).

What it covers:

- Startup with no Lua errors.
- The settings merge and typo reporting.
- Languages: `enabled`/`extra`/`disabled`, user overrides, user-only languages, invalid files,
  and that every built-in file is valid.
- Themes: every shipped theme and variant applies with the right `background`. Per-language
  switching and per-window highlights.
- Opening a file of **every** built-in language without errors. Adding a language without a
  sample extension in `tests/run.lua` fails the suite.
- Servers enabled only when installed, user plugin overrides, commands, `:checkhealth core`,
  and the async debug build helper.

Not covered (needs real toolchains): actual LSP sessions, formatting output, debug sessions.
Check those by hand when you change a language, using `:checkhealth core` on a machine with the tools.

## Format

```bash
stylua .          # config in .stylua.toml; CI fails on unformatted Lua
```

Install stylua with `:MasonInstall stylua`, `cargo install stylua`, or `npm i -g @johnnymorganz/stylua-bin`.

## CI (`.github/workflows/ci.yml`)

On every push to `main` and every pull request:

| Job | Does |
|---|---|
| stylua | `stylua --check .` |
| test | `tests/run.sh` on Ubuntu, macOS, Windows (Neovim stable), plus Ubuntu nightly (allowed to fail: an early warning) |

The repo is checked out as `$XDG_CONFIG_HOME/nvim` with separate data/state/cache folders,
so CI starts the config exactly as a new user would. Plugins come from `lazy-lock.json` and
are cached between runs.

## Weekly plugin updates (`update-plugins.yml`)

Every Monday (or manually from the Actions tab): updates all plugins, runs the test suite with
the new versions, and if it passes opens a PR `chore: update plugins` with the new `lazy-lock.json`.
Review the diff in the PR body and merge.

Pull requests opened by GitHub Actions don't trigger CI themselves. The tests already ran in
the update job, on Linux only. To get the full matrix, close and reopen the PR, or push to its branch.

## Releases (`release.yml`)

1. Move the `## [Unreleased]` notes in `CHANGELOG.md` under a new `## [X.Y.Z] - YYYY-MM-DD` heading.
2. Commit, then tag and push:

   ```bash
   git tag vX.Y.Z && git push origin main vX.Y.Z
   ```

3. The workflow runs CI, then publishes a GitHub release with that CHANGELOG section as notes.
   No section for the version means no release.

Versioning (semver, adapted to a config):

| Bump | When |
|---|---|
| MAJOR | a user must change their `lua/user/` (renamed/removed setting, changed key, removed language) |
| MINOR | new language, theme, plugin, setting, or command |
| PATCH | fixes, plugin updates |

Mark breaking changes with **BREAKING** in the changelog and say what to change.

## Dependabot

`.github/dependabot.yml` keeps the GitHub Actions versions used by the workflows up to date.
