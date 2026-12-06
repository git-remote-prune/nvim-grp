#!/usr/bin/env bash
# Install this Neovim config on Linux, macOS or WSL.
#
#   curl -fsSL https://raw.githubusercontent.com/git-remote-prune/nvim-grp/main/scripts/install.sh | bash
#   # or, from a clone:  bash scripts/install.sh [options]
#
# What it does:
#   1. checks Neovim (0.11+) and git
#   2. backs up an existing Neovim config, and its plugins/state/cache, to *.bak-<date>
#      (nothing is deleted; move the folders back to undo)
#   3. clones this repo to ~/.config/nvim (or $XDG_CONFIG_HOME/nvim)
#   4. lists missing prerequisites with the command that installs them
#      (--install-deps runs that command, with sudo where needed)
#   5. installs the plugins
# The first `nvim` start then installs the tree-sitter CLI (if needed) and the
# syntax highlighting parsers; language tools install when you open a file.
#
# Options:
#   --repo URL       repo to clone (default: the official repo)
#   --branch NAME    branch to clone (default: main)
#   --install-deps   install missing prerequisites with the system package manager
#   --yes            don't ask before backing up an existing config
#   --no-plugins     skip the plugin install (done on first start instead)
set -euo pipefail

REPO="https://github.com/git-remote-prune/nvim-grp.git"
BRANCH="main"
INSTALL_DEPS=0
ASSUME_YES=0
PLUGINS=1

while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO="$2"; shift 2 ;;
    --branch) BRANCH="$2"; shift 2 ;;
    --install-deps) INSTALL_DEPS=1; shift ;;
    --yes | -y) ASSUME_YES=1; shift ;;
    --no-plugins) PLUGINS=0; shift ;;
    -h | --help) sed -n '2,25p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1 (see --help)" >&2; exit 2 ;;
  esac
done

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/nvim"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/nvim"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/nvim"

bold() { printf '\033[1m%s\033[0m\n' "$*"; }
ok() { printf '  \033[32m✓\033[0m %s\n' "$*"; }
warn() { printf '  \033[33m!\033[0m %s\n' "$*"; }
fail() { printf '\033[31mError:\033[0m %s\n' "$*" >&2; exit 1; }
has() { command -v "$1" >/dev/null 2>&1; }

# Package manager and the package name of each prerequisite
pm=""
if [ "$(uname)" = "Darwin" ]; then
  has brew && pm=brew
elif has apt-get; then pm=apt
elif has dnf; then pm=dnf
elif has pacman; then pm=pacman
elif has zypper; then pm=zypper
fi

pkg_name() { # tool -> package name for $pm
  case "$pm:$1" in
    *:rg) echo ripgrep ;;
    apt:fd | zypper:fd) echo fd-find ;; # apt names the binary fdfind
    *:fd) echo fd ;;
    apt:cc) echo build-essential ;;
    dnf:cc) echo gcc ;;
    pacman:cc) echo base-devel ;;
    zypper:cc) echo gcc ;;
    brew:cc) echo "" ;; # macOS: xcode-select --install
    *) echo "$1" ;;
  esac
}

install_cmd() { # packages... -> command line
  case "$pm" in
    brew) echo "brew install $*" ;;
    apt) echo "sudo apt-get install -y $*" ;;
    dnf) echo "sudo dnf install -y $*" ;;
    pacman) echo "sudo pacman -S --needed --noconfirm $*" ;;
    zypper) echo "sudo zypper install -y $*" ;;
  esac
}

# ---------------------------------------------------------------------------
bold "1. Neovim and git"
has git || fail "git is required. Install it with your package manager, then rerun."
if ! has nvim; then
  fail "Neovim is not on PATH. Install 0.11 or newer: https://github.com/neovim/neovim/releases
       (Linux tarball: extract it, then add <dir>/bin to PATH in ~/.bashrc or ~/.zshrc)"
fi
nvim_version=$(nvim --version | head -1 | sed -E 's/^NVIM v([0-9]+\.[0-9]+).*/\1/')
major=${nvim_version%%.*}
minor=${nvim_version#*.}
if [ "$major" -eq 0 ] && [ "$minor" -lt 11 ]; then
  fail "Neovim $nvim_version found; 0.11 or newer is required (distro packages are often too old,
       use the release tarball or AppImage: https://github.com/neovim/neovim/releases)"
fi
ok "Neovim $(nvim --version | head -1 | cut -d' ' -f2), git $(git --version | cut -d' ' -f3)"

# ---------------------------------------------------------------------------
bold "2. Existing config"
already_ours=0
if [ -d "$CONFIG_DIR/.git" ] && git -C "$CONFIG_DIR" remote get-url origin 2>/dev/null | grep -q "${REPO%.git}"; then
  already_ours=1
  ok "$CONFIG_DIR is already this repo; pulling updates"
  git -C "$CONFIG_DIR" pull --ff-only || warn "git pull failed; continuing with the current checkout"
else
  existing=()
  for d in "$CONFIG_DIR" "$DATA_DIR" "$STATE_DIR" "$CACHE_DIR"; do
    [ -e "$d" ] && existing+=("$d")
  done
  if [ ${#existing[@]} -gt 0 ]; then
    stamp=$(date +%Y%m%d-%H%M%S)
    echo "  These folders belong to another Neovim setup and will be moved aside:"
    for d in "${existing[@]}"; do
      echo "    $d -> $d.bak-$stamp"
    done
    if [ "$ASSUME_YES" -eq 0 ]; then
      if [ -t 0 ] || [ -r /dev/tty ]; then
        read -r -p "  Continue? [y/N] " answer </dev/tty
        case "$answer" in y | Y | yes) ;; *) echo "Aborted; nothing was changed."; exit 1 ;; esac
      else
        fail "an existing config was found; rerun with --yes to back it up and continue"
      fi
    fi
    for d in "${existing[@]}"; do
      mv "$d" "$d.bak-$stamp"
      ok "moved $d -> $d.bak-$stamp"
    done
  else
    ok "no existing config"
  fi
fi

# ---------------------------------------------------------------------------
if [ "$already_ours" -eq 0 ]; then
  bold "3. Clone"
  mkdir -p "$(dirname "$CONFIG_DIR")"
  git clone --branch "$BRANCH" "$REPO" "$CONFIG_DIR"
  ok "cloned to $CONFIG_DIR"
fi

# ---------------------------------------------------------------------------
bold "4. Prerequisites"
missing=()       # tools
missing_pkgs=()  # their package names
check() { # tool, why, [alternative binaries...]
  local tool=$1 why=$2
  shift 2
  for bin in "$tool" "$@"; do
    if has "$bin"; then
      ok "$bin"
      return
    fi
  done
  warn "$tool missing: $why"
  missing+=("$tool")
  local p
  p=$(pkg_name "$tool")
  [ -n "$p" ] && missing_pkgs+=("$p")
}
check cc "C compiler, builds the syntax highlighting parsers" gcc clang
check make "builds telescope-fzf-native (faster fuzzy sorting)"
check curl "Mason downloads language tools"
check tar "Mason unpacks language tools"
check gzip "Mason unpacks language tools"
check unzip "Mason unpacks language tools"
check rg "live grep (<space>fg)"
check fd "fast file search" fdfind
has node || warn "node/npm missing: needed only for TypeScript, JSON, YAML, Bash, Markdown tools (https://nodejs.org)"
if grep -qi microsoft /proc/version 2>/dev/null; then
  has win32yank.exe || has wl-copy || has xclip ||
    warn "WSL clipboard: install win32yank.exe on the Windows side, or xclip / wl-clipboard"
fi

if [ "$(uname)" = "Darwin" ] && ! xcode-select -p >/dev/null 2>&1; then
  warn "Xcode Command Line Tools missing (C compiler): xcode-select --install"
fi

if [ ${#missing_pkgs[@]} -gt 0 ]; then
  if [ -z "$pm" ]; then
    warn "install these with your package manager: ${missing[*]}"
  else
    cmd=$(install_cmd "${missing_pkgs[@]}")
    if [ "$INSTALL_DEPS" -eq 1 ]; then
      echo "  running: $cmd"
      [ "$pm" = apt ] && sudo apt-get update -qq
      eval "$cmd"
    else
      echo
      echo "  Install them with:"
      echo "    $cmd"
      echo "  (or rerun this script with --install-deps)"
    fi
  fi
fi

# ---------------------------------------------------------------------------
if [ "$PLUGINS" -eq 1 ]; then
  bold "5. Plugins"
  nvim --headless "+Lazy! restore" +qa >/dev/null 2>&1 && ok "plugins installed" ||
    warn "plugin install reported a problem; start nvim and run :Lazy to see it"
fi

echo
bold "Done. Start nvim."
echo "  On first start the syntax highlighting parsers are built (about a minute; the"
echo "  tree-sitter CLI is installed with Mason if you don't have it). Language tools"
echo "  install the first time you open a file of that language."
echo "  Something not working? Run :checkhealth core"
