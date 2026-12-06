# Install this Neovim config on Windows (PowerShell 5.1+ or 7).
#
#   irm https://raw.githubusercontent.com/git-remote-prune/nvim-grp/main/scripts/install.ps1 | iex
#   # or, from a clone:  powershell -ExecutionPolicy Bypass -File scripts\install.ps1 [options]
#
# What it does:
#   1. checks Neovim (0.11+) and git
#   2. backs up an existing Neovim config, and its plugins/state, to *.bak-<date>
#      (nothing is deleted; move the folders back to undo)
#   3. clones this repo to %LOCALAPPDATA%\nvim
#   4. lists missing prerequisites with the winget command that installs them
#      (-InstallDeps runs it)
#   5. installs the plugins
# No Visual Studio needed: syntax highlighting parsers build with gcc (MinGW), and the
# config points the tree-sitter CLI at it. The first `nvim` start installs the
# tree-sitter CLI (if needed) and the parsers.
#
# Options:
#   -Repo URL      repo to clone (default: the official repo)
#   -Branch NAME   branch to clone (default: main)
#   -InstallDeps   install missing prerequisites with winget
#   -Yes           don't ask before backing up an existing config
#   -NoPlugins     skip the plugin install (done on first start instead)
param(
  [string]$Repo = "https://github.com/git-remote-prune/nvim-grp.git",
  [string]$Branch = "main",
  [switch]$InstallDeps,
  [switch]$Yes,
  [switch]$NoPlugins
)
$ErrorActionPreference = "Stop"

$ConfigDir = Join-Path $env:LOCALAPPDATA "nvim"
$DataDir = Join-Path $env:LOCALAPPDATA "nvim-data"

function Say($text) { Write-Host $text -ForegroundColor White }
function Ok($text) { Write-Host "  + $text" -ForegroundColor Green }
function Warn($text) { Write-Host "  ! $text" -ForegroundColor Yellow }
function Fail($text) { Write-Host "Error: $text" -ForegroundColor Red; exit 1 }
function Has($name) { [bool](Get-Command $name -ErrorAction SilentlyContinue) }

# ---------------------------------------------------------------------------
Say "1. Neovim and git"
if (-not (Has git)) { Fail "git is required: winget install Git.Git, then open a new terminal and rerun." }
if (-not (Has nvim)) { Fail "Neovim is not on PATH: winget install Neovim.Neovim, then open a new terminal and rerun." }
$verLine = (& nvim --version | Select-Object -First 1)
if ($verLine -match 'v(\d+)\.(\d+)') {
  if ([int]$Matches[1] -eq 0 -and [int]$Matches[2] -lt 11) {
    Fail "$verLine found; 0.11 or newer is required: winget upgrade Neovim.Neovim"
  }
}
Ok "$verLine, $(& git --version)"

# ---------------------------------------------------------------------------
Say "2. Existing config"
$alreadyOurs = $false
if (Test-Path (Join-Path $ConfigDir ".git")) {
  $origin = (& git -C $ConfigDir remote get-url origin 2>$null)
  if ($origin -and $origin.TrimEnd("/").Replace(".git", "") -eq $Repo.TrimEnd("/").Replace(".git", "")) {
    $alreadyOurs = $true
    Ok "$ConfigDir is already this repo; pulling updates"
    & git -C $ConfigDir pull --ff-only
    if ($LASTEXITCODE -ne 0) { Warn "git pull failed; continuing with the current checkout" }
  }
}
if (-not $alreadyOurs) {
  $existing = @($ConfigDir, $DataDir) | Where-Object { Test-Path $_ }
  if ($existing.Count -gt 0) {
    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    Write-Host "  These folders belong to another Neovim setup and will be moved aside:"
    foreach ($d in $existing) { Write-Host "    $d -> $d.bak-$stamp" }
    if (-not $Yes) {
      $answer = Read-Host "  Continue? [y/N]"
      if ($answer -notmatch '^(y|yes)$') { Write-Host "Aborted; nothing was changed."; exit 1 }
    }
    foreach ($d in $existing) {
      Move-Item $d "$d.bak-$stamp"
      Ok "moved $d -> $d.bak-$stamp"
    }
  } else {
    Ok "no existing config"
  }

  Say "3. Clone"
  & git clone --branch $Branch $Repo $ConfigDir
  if ($LASTEXITCODE -ne 0) { Fail "git clone failed" }
  Ok "cloned to $ConfigDir"
}

# ---------------------------------------------------------------------------
Say "4. Prerequisites"
# tool(s) -> winget id, and why it's needed
$checks = @(
  @{ Bins = @("gcc", "clang", "cl"); Id = "BrechtSanders.WinLibs.POSIX.UCRT"; Why = "C compiler (gcc), builds the syntax highlighting parsers" },
  @{ Bins = @("rg"); Id = "BurntSushi.ripgrep.MSVC"; Why = "live grep (<space>fg)" },
  @{ Bins = @("fd"); Id = "sharkdp.fd"; Why = "fast file search" },
  @{ Bins = @("make", "mingw32-make"); Id = $null; Why = "builds telescope-fzf-native (optional: faster fuzzy sorting; comes with MSYS2 or WinLibs)" },
  @{ Bins = @("node"); Id = "OpenJS.NodeJS.LTS"; Why = "TypeScript, JSON, YAML, Bash, Markdown tools" }
)
$toInstall = @()
foreach ($c in $checks) {
  $found = $c.Bins | Where-Object { Has $_ } | Select-Object -First 1
  if ($found) {
    Ok $found
  } else {
    Warn "$($c.Bins[0]) missing: $($c.Why)"
    if ($c.Id) { $toInstall += $c.Id }
  }
}
if ($toInstall.Count -gt 0) {
  if ($InstallDeps) {
    foreach ($id in $toInstall) {
      Write-Host "  running: winget install --id $id -e"
      & winget install --id $id -e --accept-source-agreements --accept-package-agreements
    }
    Warn "open a new terminal so the new tools are on PATH"
  } else {
    Write-Host ""
    Write-Host "  Install them with:"
    foreach ($id in $toInstall) { Write-Host "    winget install --id $id -e" }
    Write-Host "  (or rerun this script with -InstallDeps), then open a new terminal"
  }
}

# ---------------------------------------------------------------------------
if (-not $NoPlugins) {
  Say "5. Plugins"
  & nvim --headless "+Lazy! restore" +qa *> $null
  if ($LASTEXITCODE -eq 0) { Ok "plugins installed" } else { Warn "plugin install reported a problem; start nvim and run :Lazy to see it" }
}

Write-Host ""
Say "Done. Start nvim."
Write-Host "  On first start the syntax highlighting parsers are built (about a minute; the"
Write-Host "  tree-sitter CLI is installed with Mason if you don't have it). Language tools"
Write-Host "  install the first time you open a file of that language."
Write-Host "  Something not working? Run :checkhealth core"
