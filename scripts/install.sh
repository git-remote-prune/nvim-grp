#!/usr/bin/env bash
# Install this Neovim config on Linux, macOS or WSL.
#
#   curl -fsSL https://raw.githubusercontent.com/git-remote-prune/nvim-grp/main/scripts/install.sh | bash
#   # or, from a clone:  bash scripts/install.sh [options]
#
# What it does:
#   1. checks Neovim (0.11+) and git; finds a Neovim that is not on PATH and offers to add it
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
#   --yes            don't ask: back up an existing config, add Neovim to PATH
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
    -h | --help) sed -n '2,23p' "$0"; exit 0 ;;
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
can_prompt() { { : </dev/tty; } 2>/dev/null; } # a terminal to ask on (works under curl | bash)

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

nvim_version() { # binary -> "0.11" style version, empty if not Neovim
  "$1" --version 2>/dev/null | head -1 | sed -nE 's/^NVIM v([0-9]+\.[0-9]+).*/\1/p'
}
nvim_new_enough() { # binary -> success if 0.11 or newer
  local v major minor
  v=$(nvim_version "$1")
  [ -n "$v" ] || return 1
  major=${v%%.*}
  minor=${v#*.}
  [ "$major" -gt 0 ] || [ "$minor" -ge 11 ]
}

# Use nvim from PATH if it is new enough; otherwise look where the release
# tarball, Homebrew and manual installs usually put it (e.g. /opt/nvim-linux-x86_64,
# which the official instructions use but which is not on PATH until you add it).
path_nvim=$(command -v nvim 2>/dev/null || true)
nvim_bin=""
for c in "$path_nvim" \
  /opt/nvim*/bin/nvim /usr/local/nvim*/bin/nvim \
  "$HOME"/.local/nvim*/bin/nvim "$HOME"/nvim*/bin/nvim "$HOME"/.local/opt/nvim*/bin/nvim \
  "$HOME"/.local/bin/nvim /usr/local/bin/nvim /snap/bin/nvim \
  /home/linuxbrew/.linuxbrew/bin/nvim "$HOME"/.linuxbrew/bin/nvim /opt/homebrew/bin/nvim; do
  [ -n "$c" ] && [ -x "$c" ] || continue
  if nvim_new_enough "$c"; then
    nvim_bin=$c
    break
  fi
done

if [ -z "$nvim_bin" ]; then
  if [ -n "$path_nvim" ]; then
    fail "Neovim $(nvim_version "$path_nvim") found at $path_nvim; 0.11 or newer is required
       (distro packages are often too old; use the release tarball or AppImage:
       https://neovim.io/doc/install/)"
  fi
  fail "Neovim not found. Install 0.11 or newer: https://neovim.io/doc/install/
       (Linux tarball: extract it, then add <dir>/bin to PATH in ~/.bashrc or ~/.zshrc)"
fi

if [ "$nvim_bin" != "$path_nvim" ]; then
  nvim_dir=$(dirname "$nvim_bin")
  export PATH="$nvim_dir:$PATH" # for the rest of this script
  if [ -n "$path_nvim" ]; then
    warn "nvim on PATH ($path_nvim) is older than 0.11; using $nvim_bin"
  else
    warn "Neovim found at $nvim_bin, but $nvim_dir is not on PATH"
  fi

  # Offer to put it on PATH for new shells
  case "$(basename "${SHELL:-bash}")" in
    zsh) rc="$HOME/.zshrc"; line="export PATH=\"$nvim_dir:\$PATH\"" ;;
    fish) rc="${XDG_CONFIG_HOME:-$HOME/.config}/fish/config.fish"; line="fish_add_path --prepend $nvim_dir" ;;
    bash) rc="$HOME/.bashrc"; line="export PATH=\"$nvim_dir:\$PATH\"" ;;
    *) rc="$HOME/.profile"; line="export PATH=\"$nvim_dir:\$PATH\"" ;;
  esac
  if [ -f "$rc" ] && grep -qF "$nvim_dir" "$rc"; then
    ok "$rc already adds $nvim_dir to PATH; open a new terminal to pick it up"
  else
    add_path=0
    if [ "$ASSUME_YES" -eq 1 ]; then
      add_path=1
    elif can_prompt; then
      read -r -p "  Add $nvim_dir to PATH in $rc? [Y/n] " answer </dev/tty || answer=n
      case "$answer" in "" | y | Y | yes) add_path=1 ;; esac
    fi
    if [ "$add_path" -eq 1 ]; then
      mkdir -p "$(dirname "$rc")"
      printf '\n# Neovim (added by nvim-grp install.sh)\n%s\n' "$line" >>"$rc"
      ok "added to $rc; open a new terminal (or run: source $rc)"
    else
      warn "add this line to $rc so nvim starts from a new terminal:"
      echo "      $line"
    fi
  fi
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
      if can_prompt; then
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
