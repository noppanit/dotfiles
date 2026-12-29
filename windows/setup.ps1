# Gets Windows 10 ready for these dotfiles: Git, Ubuntu on WSL2, and WezTerm opening into it.
# Run in a normal PowerShell window, NOT as Administrator: winget refuses to install per-user
# apps such as Claude Code from an elevated one. Windows asks for permission when a step needs it.
# Safe to run again, e.g. after the reboot.
param([string]$Ref = 'main') # branch to set up from
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$env:WSL_UTF8 = '1'
$raw = "https://raw.githubusercontent.com/noppanit/dotfiles/$Ref"

$me = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
if ($me.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this from a normal PowerShell window, not as Administrator.'
}

if ([Environment]::OSVersion.Version.Build -lt 19041) {
    throw 'WSL2 needs Windows 10 version 2004 (build 19041) or later. Run Windows Update first.'
}

# Before Ubuntu, so Git works on Windows from the first run, without waiting for the reboot.
$gitSetup = Join-Path $env:TEMP 'dotfiles-git.ps1'
try {
    Invoke-WebRequest -UseBasicParsing "$raw/windows/git.ps1" -OutFile $gitSetup
    & $gitSetup -Ref $Ref
} catch {
    Write-Warning "Could not set up Git on Windows: $_"
}

# Older wsl.exe builds print UTF-16 and ignore WSL_UTF8, so strip the null characters.
$distros = @(wsl.exe --list --quiet) | ForEach-Object { ($_ -replace "`0", '').Trim() }
if ($distros -notcontains 'Ubuntu') {
    Write-Host '==> Installing WSL2 and Ubuntu'
    $install = Start-Process wsl.exe -ArgumentList '--install', '-d', 'Ubuntu' -Verb RunAs -Wait -PassThru
    if ($install.ExitCode -ne 0) {
        throw "wsl --install failed (exit $($install.ExitCode)). Check that virtualization is enabled in the BIOS."
    }
    Write-Host 'Reboot Windows, finish creating your Ubuntu user, then run this script again.'
    return
}

Write-Host '==> Updating WSL (needed for systemd)'
wsl.exe --update
if ($LASTEXITCODE -ne 0) { Write-Warning 'wsl --update failed; run it by hand if bootstrap.sh cannot start systemd.' }
wsl.exe --set-version Ubuntu 2 | Out-Null

# Claude Code is also installed on Windows itself, so it can help if Ubuntu ever breaks.
Write-Host '==> WezTerm and Claude Code'
if (Get-Command winget.exe -ErrorAction SilentlyContinue) {
    foreach ($id in 'wez.wezterm', 'Anthropic.ClaudeCode') {
        winget.exe install --id $id --exact --accept-source-agreements --accept-package-agreements
    }
} else {
    Write-Warning 'winget not found. Install "App Installer" from the Microsoft Store, then run this again.'
}

# Installed for your user only, so it needs no administrator rights (Windows 10 1809 or later).
Write-Host '==> Hack Nerd Font'
$fonts = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
if (-not (Test-Path (Join-Path $fonts 'HackNerdFont-Regular.ttf'))) {
    try {
        $zip = Join-Path $env:TEMP 'Hack.zip'
        $unzipped = Join-Path $env:TEMP 'HackNerdFont'
        Invoke-WebRequest -UseBasicParsing 'https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/Hack.zip' -OutFile $zip
        if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne '8ca33a60c791392d872b80d26c42f2bfa914a480f9eb2d7516d9f84373c36897') {
            throw 'the download does not match the expected checksum'
        }
        Expand-Archive $zip $unzipped -Force
        New-Item -ItemType Directory -Force $fonts | Out-Null
        $key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
        if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
        # Regular goes last: its presence marks the install as complete.
        foreach ($style in 'Bold', 'Italic', 'BoldItalic', 'Regular') {
            $file = "HackNerdFont-$style.ttf"
            Copy-Item (Join-Path $unzipped $file) $fonts -Force
            New-ItemProperty -Path $key -Name "Hack Nerd Font $style (TrueType)" -Value (Join-Path $fonts $file) -PropertyType String -Force | Out-Null
        }
    } catch {
        Write-Warning "Could not install the font, WezTerm will use a stand-in: $_"
    }
}

$config = Join-Path $env:USERPROFILE '.wezterm.lua'
if ((Test-Path $config) -and -not (Test-Path "$config.bak")) { Copy-Item $config "$config.bak" }
Invoke-WebRequest -UseBasicParsing "$raw/home/.config/wezterm/wezterm.lua" -OutFile $config

Write-Host '==> "Keep Ubuntu awake" desktop icon'
$folder = Join-Path $env:LOCALAPPDATA 'dotfiles'
New-Item -ItemType Directory -Force $folder | Out-Null
$keepAwake = Join-Path $folder 'keep-awake.ps1'
Invoke-WebRequest -UseBasicParsing "$raw/windows/keep-awake.ps1" -OutFile $keepAwake
$link = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Keep Ubuntu awake.lnk'
$shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut($link)
$shortcut.TargetPath = 'powershell.exe'
$shortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$keepAwake`""
$shortcut.Save()

Write-Host ''
Write-Host 'Done. Open WezTerm and run:'
Write-Host "  git clone -b $Ref https://github.com/noppanit/dotfiles ~/code/dotfiles"
Write-Host '  cd ~/code/dotfiles'
Write-Host '  ./bootstrap.sh'
