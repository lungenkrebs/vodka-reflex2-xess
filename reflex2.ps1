param(
  [ValidateSet('status','start-on','start-off','toggle','install','restore','log')]
  [string]$Action = 'status'
)
$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------------
# Unofficial patch: Reflex 2 Frame Warp + XeSS Frame Generation for VODKA.
# Built for VODKA 0.7.0 (upstream commit ad61e45734ef).
# ---------------------------------------------------------------------------
$Repo = 'lungenkrebs/vodka-reflex2-xess'                # GitHub "owner/repo", set by the packager
$ExpectedExeSha = '46AF5161104BF49AA5F61798B4330112B77E88C6F747ABD1CF563B33DFD0CC59'   # SHA-256 of the release vodka.exe (set by packager)
$Pinned = ($ExpectedExeSha -match '^[0-9A-Fa-f]{64}$')
$PatchFor = '0.7.0'

function Get-Ctx {
    $cfg = Join-Path $env:APPDATA 'app.skuza.vodka\launcher-config.json'
    if (-not (Test-Path $cfg)) {
        throw "VODKA launcher settings not found: $cfg - start the VODKA launcher once first."
    }
    $c = Get-Content $cfg -Raw | ConvertFrom-Json
    $vodka = Split-Path -Parent $c.paths.larpExe
    $data  = $c.paths.dataDir
    $profile = Get-ChildItem $data -Directory |
        Where-Object { $_.Name -notmatch '\.bak' } |
        Where-Object { Test-Path (Join-Path $_.FullName 'settings.ini') } |
        Sort-Object { (Get-Item (Join-Path $_.FullName 'settings.ini')).LastWriteTime } -Descending |
        Select-Object -First 1
    [pscustomobject]@{
        Vodka    = $vodka
        Data     = $data
        Settings = if ($profile) { Join-Path $profile.FullName 'settings.ini' } else { $null }
    }
}

function Get-VodkaVersion($vodka) {
    $cl = Join-Path $vodka 'CHANGELOG.md'
    if (Test-Path $cl) {
        $line = Get-Content $cl | Where-Object { $_ -match '^## ' } | Select-Object -First 1
        if ($line) {
            $m = [regex]::Match($line, '\d+\.\d+(?:\.\d+)*')
            if ($m.Success) { return $m.Value }
        }
    }
    return '?'
}

function Get-Warp($settings) {
    if (-not $settings -or -not (Test-Path $settings)) { return 'off' }
    $t = [IO.File]::ReadAllText($settings)
    if ($t -match '(?m)^frame_warp\s*=\s*(\S+)') { return $Matches[1] }
    return 'off'
}

function Set-Warp($settings, $state) {
    $t = [IO.File]::ReadAllText($settings)
    if ($t -match '(?m)^frame_warp\s*=') {
        $t = [regex]::Replace($t, '(?m)^frame_warp\s*=.*$', "frame_warp = $state")
    } else {
        $t = $t.TrimEnd() + "`r`nframe_warp = $state`r`n"
    }
    [IO.File]::WriteAllText($settings, $t, (New-Object System.Text.UTF8Encoding($false)))
}

function Get-ExeState($ctx) {
    $exe = Join-Path $ctx.Vodka 'vodka.exe'
    if (-not (Test-Path $exe)) { return 'missing' }
    if (-not $Pinned) { return 'unknown' }
    $h = (Get-FileHash $exe -Algorithm SHA256).Hash
    if ($h -eq $ExpectedExeSha) { return 'patched' }
    return 'original'
}

function Show-Status($ctx) {
    $ver = Get-VodkaVersion $ctx.Vodka
    $dll = Join-Path $ctx.Vodka 'dlss\nvngx_latewarp.dll'
    $state = Get-Warp $ctx.Settings
    $exeState = Get-ExeState $ctx

    Write-Host ("  VODKA        : {0}   ({1})" -f $ver, $ctx.Vodka)
    switch ($exeState) {
        'patched'  { Write-Host "  Patch        : installed (XeSS FG + Frame Warp)" -ForegroundColor Green }
        'original' { Write-Host "  Patch        : NOT installed (choose 4)" -ForegroundColor Yellow }
        'missing'  { Write-Host "  Patch        : vodka.exe missing" -ForegroundColor Red }
        default    { Write-Host "  Patch        : unknown (no release hash in script)" -ForegroundColor Yellow }
    }
    if (Test-Path $dll) {
        $i = Get-Item $dll
        Write-Host ("  latewarp DLL : OK  {0}  ({1:N0} KB)" -f $i.VersionInfo.FileVersion, ($i.Length / 1KB))
    } else {
        Write-Host "  latewarp DLL : MISSING (installed together with the patch)" -ForegroundColor Yellow
    }
    if ($state -eq 'on') { Write-Host "  frame_warp   : ON" -ForegroundColor Green }
    else { Write-Host "  frame_warp   : OFF" -ForegroundColor Yellow }

    $log = Join-Path $env:APPDATA 'app.skuza.vodka\logs\launcher.log'
    if ((Test-Path $log) -and $state -eq 'on') {
        $tail = Get-Content $log -Tail 4000 | ForEach-Object { $_ -replace '\x1b\[[0-9;]*m', '' }
        $last = $tail | Where-Object { $_ -match 'frame warp \(Reflex 2\): telemetry' } | Select-Object -Last 1
        if ($last) {
            $tstr = ''
            if ($last -match 'T(\d{2}:\d{2}:\d{2})') { $tstr = $Matches[1] }
            if ($last -match 'age_ms=([\d\.]+).*warp_deg=([\d\.]+).*warped=(\d+)') {
                Write-Host ("  Last warp    : {0}  age={1} ms  warp={2} deg  frames={3}" -f $tstr, $Matches[1], $Matches[2], $Matches[3])
            }
        }
    }
}

function Install-Latewarp($ctx) {
    $target = Join-Path $ctx.Vodka 'dlss\nvngx_latewarp.dll'
    if (Test-Path $target) { return }
    $st = Join-Path $env:TEMP 'vodka-reflex2'
    New-Item -ItemType Directory -Force $st | Out-Null
    $dd = Join-Path $st 'DepotDownloader.exe'
    if (-not (Test-Path $dd)) {
        $zip = Join-Path $st 'DepotDownloader-windows-x64.zip'
        Write-Host "  Downloading DepotDownloader (about 32 MB, one time)..."
        (New-Object Net.WebClient).DownloadFile(
            'https://github.com/SteamRE/DepotDownloader/releases/download/DepotDownloader_3.4.0/DepotDownloader-windows-x64.zip',
            $zip)
        Expand-Archive -Path $zip -DestinationPath $st -Force
    }
    Write-Host ""
    Write-Host "  THE FINALS must be in your Steam library (free; it does not need to be installed)."
    Write-Host "  Scan the QR code with the Steam mobile app."
    Write-Host ""
    $dir = Join-Path $st 'finals'
    & $dd -app 2073850 -qr -filelist (Join-Path $PSScriptRoot 'filelist.txt') -dir $dir
    if ($LASTEXITCODE -ne 0) { throw "Steam download failed (exit $LASTEXITCODE). Is THE FINALS in your library?" }
    $dll = Get-ChildItem $dir -Recurse -Filter 'nvngx_latewarp.dll' -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $dll) { throw "nvngx_latewarp.dll was not downloaded" }
    New-Item -ItemType Directory -Force (Join-Path $ctx.Vodka 'dlss') | Out-Null
    Copy-Item $dll.FullName $target -Force
    Write-Host "  latewarp DLL installed." -ForegroundColor Green
}

function Install-Patch($ctx) {
    $ver = Get-VodkaVersion $ctx.Vodka
    if ($ver -ne $PatchFor) {
        Write-Host ("  This patch is built for VODKA {0}. Installed: {1}." -f $PatchFor, $ver) -ForegroundColor Yellow
        Write-Host "  Update VODKA to 0.7.0 first (or wait for a patch for your version)."
        return
    }

    $exe = Join-Path $ctx.Vodka 'vodka.exe'
    if ((Get-ExeState $ctx) -eq 'patched') {
        Write-Host "  Patch already installed." -ForegroundColor Green
    } else {
        $url = "https://github.com/$Repo/releases/latest/download/vodka.exe"
        $tmp = Join-Path $env:TEMP 'vodka-reflex2-vodka.exe'
        Write-Host "  Downloading patched vodka.exe from GitHub..."
        (New-Object Net.WebClient).DownloadFile($url, $tmp)
        $h = (Get-FileHash $tmp -Algorithm SHA256).Hash
        if ($Pinned -and $h -ne $ExpectedExeSha) {
            Remove-Item $tmp -Force
            throw "Downloaded file has the wrong SHA-256. Aborted."
        }
        $bak = Join-Path $ctx.Vodka ("vodka.exe.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
        Copy-Item $exe $bak -Force
        Copy-Item $tmp $exe -Force
        Remove-Item $tmp -Force
        Write-Host ("  Patched exe installed. Original saved as {0}" -f (Split-Path $bak -Leaf)) -ForegroundColor Green
    }

    Install-Latewarp $ctx
    if ($ctx.Settings) {
        Set-Warp $ctx.Settings 'on'
        Write-Host "  frame_warp = on" -ForegroundColor Green
    }
    Write-Host ""
    Write-Host "  Done. Choose 1 to play."
}

function Start-Vodka($ctx, $warp) {
    if (-not $ctx.Settings) { throw "settings.ini not found" }
    if ((Get-ExeState $ctx) -ne 'patched') {
        Write-Host "  Installing the patch first..." -ForegroundColor Yellow
        Install-Patch $ctx
        if ((Get-ExeState $ctx) -ne 'patched') { return }
    }
    Set-Warp $ctx.Settings $warp
    $env:LARP_FRAME_WARP_WITH_FG = '1'
    # Third-person double edges: aim a little behind the input and cap the warp angle.
    # Calmer: 15 / 0.8. Remove the lines for the full effect (first person).
    $env:LARP_FRAME_WARP_INPUT_DELAY_MS = '8'
    $env:LARP_FRAME_WARP_MAX_DEG = '1.2'
    $launcher = Join-Path $ctx.Vodka 'vodka-launcher.exe'
    if (-not (Test-Path $launcher)) { throw "vodka-launcher.exe not found: $launcher" }
    Write-Host ("  frame_warp = {0}  -  starting VODKA..." -f $warp) -ForegroundColor Green
    Start-Sleep -Milliseconds 600
    Start-Process -FilePath $launcher -WorkingDirectory $ctx.Vodka
}

function Restore-Original($ctx) {
    $baks = Get-ChildItem $ctx.Vodka -Filter 'vodka.exe.bak-*' -File | Sort-Object LastWriteTime -Descending
    if (-not $baks) { Write-Host "  No backup found." -ForegroundColor Yellow; return }
    $bak = $baks | Select-Object -First 1
    Copy-Item $bak.FullName (Join-Path $ctx.Vodka 'vodka.exe') -Force
    Write-Host ("  Restored {0}" -f $bak.Name) -ForegroundColor Green
}

$ctx = Get-Ctx

switch ($Action) {
    'status'    { Show-Status $ctx }
    'start-on'  { Start-Vodka $ctx 'on' }
    'start-off' { Start-Vodka $ctx 'off' }
    'toggle' {
        $old = Get-Warp $ctx.Settings
        $new = if ($old -eq 'on') { 'off' } else { 'on' }
        Set-Warp $ctx.Settings $new
        Write-Host ("  frame_warp: {0} -> {1}" -f $old, $new) -ForegroundColor Cyan
    }
    'install'   { Install-Patch $ctx }
    'restore'   { Restore-Original $ctx }
    'log' {
        $log = Join-Path $env:APPDATA 'app.skuza.vodka\logs\launcher.log'
        if (-not (Test-Path $log)) { Write-Host "  No log found."; return }
        $tail = Get-Content $log -Tail 4000 | ForEach-Object { $_ -replace '\x1b\[[0-9;]*m', '' }
        Write-Host "  Last Frame Warp lines:"
        $tail | Where-Object { $_ -match 'frame warp' } | Select-Object -Last 8 | ForEach-Object {
            if ($_ -match '(\d{2}:\d{2}:\d{2}).*(frame warp.*)$') { Write-Host ("   {0}  {1}" -f $Matches[1], $Matches[2]) }
            else { Write-Host ("   " + $_) }
        }
    }
}
