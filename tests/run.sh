#!/usr/bin/env bash
# Runs the test suite headless. Usage: tests/run.sh   (NVIM=/path/to/nvim to override)
# Must run from a checkout that IS the Neovim config dir (stdpath("config")), as in CI.
set -euo pipefail
cd "$(dirname "$0")/.."
NVIM="${NVIM:-nvim}"
"$NVIM" --headless --cmd "luafile tests/bootstrap.lua" -c "luafile tests/run.lua"
