@echo off
rem  New Horizons II - installer and updater
rem  Put this file in the profile folder and double-click it. Run it again to update.
rem  The next line must stay one line: an update replaces this file while it runs.
setlocal & set "NH_SELF=%~f0" & powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:NH_SELF); & ([scriptblock]::Create($t.Substring($t.LastIndexOf('#PS-START'))))" & echo. & pause & exit /b

#PS-START
# ---- Settings ---------------------------------------------------------------
$Repo   = 'https://github.com/ArmoredFuzzball/Wildlands-New-Horizons-II.git'
$Branch = 'moonshot2'
$GitUrl = 'https://github.com/git-for-windows/git/releases/download/v2.56.1.windows.2/PortableGit-2.56.1.2-64-bit.7z.exe'
$GitSha = '61c3b2828a05e801c8b0f70abfd6df3d8af8c25dfd117d96aadb28f6f326f391'
# -----------------------------------------------------------------------------

$ErrorActionPreference = 'Stop'
$Root    = Split-Path -Parent $env:NH_SELF
$GitHome = Join-Path $Root '.portable-git'
$Git     = Join-Path $GitHome 'cmd\git.exe'
$DotGit  = Join-Path $Root '.git'
$Options = Join-Path $Root 'options.txt'
$Saved   = Join-Path $DotGit 'nh-options.txt'     # the player's options.txt during an update
$Marker  = Join-Path $DotGit 'nh-installer'       # only folders set up by this script have it

function Say($text, $color = 'Cyan') { Write-Host ''; Write-Host $text -ForegroundColor $color }

function Invoke-Git {
    & $Git -C $Root -c safe.directory=* -c core.longpaths=true -c core.autocrlf=false @args
    if ($LASTEXITCODE -ne 0) { throw "Git could not finish (git $($args[0]), code $LASTEXITCODE). Check your internet connection and free disk space, then run this again." }
}

function Confirm-Yes($question, [switch]$DefaultNo) {
    $hint = if ($DefaultNo) { '[y/N]' } else { '[y/n]' }
    while ($true) {
        $answer = Read-Host "$question $hint"
        if ($null -eq $answer) { return $false }
        if ($DefaultNo -and $answer.Trim() -eq '') { return $false }
        if ($answer -match '^\s*(y|yes)\s*$') { return $true }
        if ($answer -match '^\s*(n|no)\s*$')  { return $false }
    }
}

function Install-Git {
    if (Test-Path -LiteralPath $Git) { return }
    Say 'Downloading portable Git (about 66 MB)...'
    $exe = Join-Path $Root '.portable-git-download.exe'
    $tmp = Join-Path $Root '.portable-git-new'
    try {
        & "$env:SystemRoot\System32\curl.exe" -fL --retry 3 --progress-bar -o $exe $GitUrl
        if ($LASTEXITCODE -ne 0) { throw 'Portable Git could not be downloaded. Check your internet connection and run this again.' }
        if ((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -ne $GitSha) { throw 'The Git download is damaged. Run this again.' }
        Say 'Unpacking portable Git...'
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }
        $p = Start-Process -FilePath $exe -ArgumentList '-y', "-o`"$tmp`"" -Wait -PassThru
        if ($p.ExitCode -ne 0 -or -not (Test-Path -LiteralPath (Join-Path $tmp 'cmd\git.exe'))) { throw 'Portable Git could not be unpacked. Check your free disk space and run this again.' }
        if (Test-Path -LiteralPath $GitHome) { Remove-Item -LiteralPath $GitHome -Recurse -Force }
        Move-Item -LiteralPath $tmp -Destination $GitHome
    } finally {
        if (Test-Path -LiteralPath $exe) { Remove-Item -LiteralPath $exe -Force -ErrorAction SilentlyContinue }
    }
}

function Assert-GameClosed {
    $mods = Join-Path $Root 'mods'
    if (-not (Test-Path -LiteralPath $mods)) { return }
    foreach ($jar in Get-ChildItem -LiteralPath $mods -Filter *.jar -File) {
        try { [IO.File]::Open($jar.FullName, 'Open', 'Read', 'None').Dispose() }
        catch { throw "Minecraft seems to be running ($($jar.Name) is in use). Close the game and run this again." }
    }
}

try {
    # Ignore any Git settings the player already has.
    Get-ChildItem Env:GIT_* | ForEach-Object { Remove-Item -LiteralPath "Env:$($_.Name)" }
    $env:GIT_CONFIG_GLOBAL = 'NUL'
    $env:GIT_TERMINAL_PROMPT = '0'

    Say 'New Horizons II - install / update' 'Green'
    Write-Host "Folder: $Root"

    if ((Test-Path -LiteralPath $DotGit) -and -not (Test-Path -LiteralPath $Marker)) {
        throw 'This folder is already a Git repository that this script did not create. Nothing was changed.'
    }

    Assert-GameClosed

    if (-not (Test-Path -LiteralPath $DotGit)) {
        Write-Host ''
        Write-Host 'The modpack will be installed into this folder. Files with the same names are overwritten.'
        if (Test-Path -Path (Join-Path ([WildcardPattern]::Escape($Root)) 'mods\*.jar')) {
            Write-Host 'WARNING: this profile already has mods. They stay and can clash with the pack. An empty profile is safer.' -ForegroundColor Yellow
        }
        if (-not (Confirm-Yes 'Is this the right profile folder?')) { Say 'Cancelled. Nothing was changed.' 'Yellow'; return }
    }

    Install-Git

    if (-not (Test-Path -LiteralPath $DotGit)) {
        $null = New-Item -ItemType Directory -Path $DotGit
        $null = New-Item -ItemType File -Path $Marker
    }
    Invoke-Git init -q
    Get-ChildItem -LiteralPath $DotGit -Filter *.lock -File -Force | Remove-Item -Force      # left by a closed window
    Invoke-Git config core.autocrlf false
    Invoke-Git config core.longpaths true
    [IO.File]::WriteAllText((Join-Path $DotGit 'info\exclude'), "/.portable-git*`n")

    # An earlier update was closed halfway: put the player's options back first.
    if (Test-Path -LiteralPath $Saved) { Move-Item -LiteralPath $Saved -Destination $Options -Force }

    $null = & $Git -C $Root -c safe.directory=* rev-parse -q --verify HEAD
    $isUpdate = $LASTEXITCODE -eq 0

    if ($isUpdate) { Say 'Downloading the update...' } else { Say 'Downloading the modpack (about 900 MB, this can take a while)...' }
    Invoke-Git fetch --depth 1 --no-tags --progress $Repo "+refs/heads/${Branch}:refs/nh/latest"

    $keep = $false
    if ($isUpdate -and (Test-Path -LiteralPath $Options)) {
        & $Git -C $Root -c safe.directory=* -c core.autocrlf=false diff --quiet --ignore-space-at-eol refs/nh/latest -- options.txt
        if ($LASTEXITCODE -ne 0) {
            Say 'Your options.txt (video, sound, keybinds and other game settings) differs from the pack''s version.' 'Yellow'
            $keep = -not (Confirm-Yes 'Overwrite YOUR options.txt with the pack''s version?' -DefaultNo)
        }
    }

    Assert-GameClosed
    Say 'Installing files...'
    if ($keep) { Copy-Item -LiteralPath $Options -Destination $Saved -Force }
    try { Invoke-Git reset --hard refs/nh/latest }
    finally { if ($keep) { Move-Item -LiteralPath $Saved -Destination $Options -Force } }

    if ($keep) { Write-Host 'Your options.txt was kept.' }
    Say 'Done. You can start the game from the Modrinth App.' 'Green'
} catch {
    Say "FAILED: $($_.Exception.Message)" 'Red'
}
