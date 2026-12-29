# Gets Git ready on Windows itself: Git, the GitHub CLI and the settings from home/.gitconfig.
# setup.ps1 runs this, and it also works on its own. Safe to run again, e.g. to update the settings.
param([string]$Ref = 'main') # branch or commit to take the settings from
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$raw = "https://raw.githubusercontent.com/noppanit/dotfiles/$Ref"

Write-Host '==> Git and the GitHub CLI'
$apps = [ordered]@{ git = 'Git.Git'; gh = 'GitHub.cli' }
foreach ($command in $apps.Keys) {
    if (Get-Command "$command.exe" -ErrorAction SilentlyContinue) { continue }
    if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
        throw 'winget not found. Install "App Installer" from the Microsoft Store, then run this again.'
    }
    winget.exe install --id $apps[$command] --exact --source winget --accept-source-agreements --accept-package-agreements
    # Installers only change PATH for new windows, so pick the change up here.
    $env:Path = @(
        $env:Path
        [Environment]::GetEnvironmentVariable('Path', 'Machine')
        [Environment]::GetEnvironmentVariable('Path', 'User')
    ) -join ';'
    if (-not (Get-Command "$command.exe" -ErrorAction SilentlyContinue)) {
        throw "$($apps[$command]) did not install. Run this again, or install it by hand."
    }
}

Write-Host '==> Git settings'
$folder = Join-Path $env:LOCALAPPDATA 'dotfiles'
New-Item -ItemType Directory -Force $folder | Out-Null
Invoke-WebRequest -UseBasicParsing "$raw/home/.gitconfig" -OutFile (Join-Path $folder 'gitconfig-shared')
Invoke-WebRequest -UseBasicParsing "$raw/windows/gitconfig" -OutFile (Join-Path $folder 'gitconfig')

# Included from ~/.gitconfig rather than replacing it, so settings already there are kept.
# The pattern makes a second run update the same line instead of adding another.
$include = (Join-Path $folder 'gitconfig') -replace '\\', '/'
git.exe config --global --replace-all include.path $include '/dotfiles/gitconfig$'
if ($LASTEXITCODE -ne 0) { throw 'Could not update ~/.gitconfig.' }

Write-Host 'Git is ready. To sign in to GitHub, once, open a new PowerShell window and run: gh auth login'
