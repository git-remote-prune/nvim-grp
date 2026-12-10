# Install this Neovim config on Windows (PowerShell 5.1+ or 7).
#
#   irm https://raw.githubusercontent.com/git-remote-prune/nvim-grp/main/scripts/install.ps1 | iex
#   # or, from a clone:  powershell -ExecutionPolicy Bypass -File scripts\install.ps1 [options]
#
# What it does:
#   1. checks Neovim (0.11+) and git; finds a Neovim that is not on PATH and offers to add it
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
#   -Yes           don't ask: back up an existing config, add Neovim to the user PATH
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
# Tools installed after this terminal was opened (winget, MSI) are on the saved
# PATH but not yet on this session's; pick them up.
function SavedPath {
  @([Environment]::GetEnvironmentVariable("Path", "Machine"), [Environment]::GetEnvironmentVariable("Path", "User")) -join ";"
}
$env:Path = "$env:Path;$(SavedPath)"

if (-not (Has git)) { Fail "git is required: winget install Git.Git, then open a new terminal and rerun." }

function NvimVersion($exe) { # -> [version] such as 0.11, or $null if not Neovim
  try { $line = (& $exe --version 2>$null | Select-Object -First 1) } catch { return $null }
  if ($line -match '^NVIM v(\d+)\.(\d+)') { return [version]"$($Matches[1]).$($Matches[2])" }
  return $null
}

# Use nvim from PATH if it is new enough; otherwise look where the installer,
# scoop, choco and an extracted release zip usually put it.
$pathNvim = (Get-Command nvim -ErrorAction SilentlyContinue | Select-Object -First 1).Source
$candidates = @(
  $pathNvim,
  "$env:ProgramFiles\Neovim\bin\nvim.exe",
  "${env:ProgramFiles(x86)}\Neovim\bin\nvim.exe",
  "$env:LOCALAPPDATA\Programs\Neovim\bin\nvim.exe",
  "$env:USERPROFILE\scoop\apps\neovim\current\bin\nvim.exe",
  "$env:ChocolateyToolsLocation\neovim\nvim-win64\bin\nvim.exe",
  "C:\tools\neovim\nvim-win64\bin\nvim.exe",
  "C:\tools\nvim-win64\bin\nvim.exe",
  "C:\nvim-win64\bin\nvim.exe",
  "$env:LOCALAPPDATA\nvim-win64\bin\nvim.exe",
  "$env:USERPROFILE\nvim-win64\bin\nvim.exe",
  "$env:USERPROFILE\Downloads\nvim-win64\bin\nvim.exe",
  "$env:USERPROFILE\Downloads\nvim-win64\nvim-win64\bin\nvim.exe"
)
$nvimExe = $null
foreach ($c in $candidates) {
  if (-not $c -or -not (Test-Path -LiteralPath $c -PathType Leaf)) { continue }
  $v = NvimVersion $c
  if ($v -and $v -ge [version]"0.11") { $nvimExe = $c; break }
}

if (-not $nvimExe) {
  if ($pathNvim) {
    Fail "Neovim $(NvimVersion $pathNvim) found at $pathNvim; 0.11 or newer is required: winget upgrade Neovim.Neovim"
  }
  Fail "Neovim not found: winget install Neovim.Neovim, then rerun."
}

if ($nvimExe -ne $pathNvim) {
  $nvimDir = Split-Path $nvimExe
  $env:Path = "$nvimDir;$env:Path" # for the rest of this script
  if ($pathNvim) {
    Warn "nvim on PATH ($pathNvim) is older than 0.11; using $nvimExe for this install"
    Warn "uninstall the old one, or move $nvimDir ahead of $(Split-Path $pathNvim) on PATH"
  } else {
    Warn "Neovim found at $nvimExe, but $nvimDir is not on PATH"
  }
}

if (-not $pathNvim) {
  # Offer to put it on the user PATH for new terminals
  $add = [bool]$Yes
  if (-not $add) {
    try { $answer = Read-Host "  Add $nvimDir to your user PATH? [Y/n]" } catch { $answer = "n" }
    $add = $answer -match '^(|y|yes)$'
  }
  if ($add) {
    # Edit the registry value directly so %VAR% entries in it stay unexpanded
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Environment", $true)
    $raw = $key.GetValue("Path", "", "DoNotExpandEnvironmentNames")
    $new = if ($raw) { "$($raw.TrimEnd(';'));$nvimDir" } else { $nvimDir }
    $key.SetValue("Path", $new, "ExpandString")
    $key.Close()
    # Tell Explorer the environment changed, so new terminals see it
    [Environment]::SetEnvironmentVariable("NVIM_GRP_INSTALL", "1", "User")
    [Environment]::SetEnvironmentVariable("NVIM_GRP_INSTALL", $null, "User")
    Ok "added $nvimDir to your user PATH; open a new terminal to pick it up"
  } else {
    Warn "add $nvimDir to PATH (Settings > System > About > Advanced system settings > Environment Variables)"
  }
}
Ok "$(& $nvimExe --version | Select-Object -First 1), $(& git --version)"

# ---------------------------------------------------------------------------
Say "2. Existing config"
$alreadyOurs = $false
if (Test-Path (Join-Path $ConfigDir ".git")) {
  $origin = & { $ErrorActionPreference = "Continue"; & git -C $ConfigDir remote get-url origin 2>$null }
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
      try { $answer = Read-Host "  Continue? [y/N]" }
      catch { Fail "an existing config was found; rerun with -Yes to back it up and continue" }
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
  # Headless nvim prints messages to stderr; under "Stop", Windows PowerShell 5.1
  # turns redirected stderr into a terminating error, so relax it for this call.
  & { $ErrorActionPreference = "Continue"; & nvim --headless "+Lazy! restore" +qa *> $null }
  if ($LASTEXITCODE -eq 0) { Ok "plugins installed" } else { Warn "plugin install reported a problem; start nvim and run :Lazy to see it" }
}

Write-Host ""
Say "Done. Start nvim."
Write-Host "  On first start the syntax highlighting parsers are built (about a minute; the"
Write-Host "  tree-sitter CLI is installed with Mason if you don't have it). Language tools"
Write-Host "  install the first time you open a file of that language."
Write-Host "  Something not working? Run :checkhealth core"
