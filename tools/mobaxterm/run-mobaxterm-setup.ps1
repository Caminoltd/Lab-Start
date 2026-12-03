# run-mobaxterm-setup.ps1
# irm https://raw.githubusercontent.com/Caminoltd/Lab-Start/main/tools/mobaxterm/run-mobaxterm-setup.ps1 | iex

$ErrorActionPreference = 'Stop'
Write-Host "=== MobaXterm Setup ===" -ForegroundColor Cyan

# Install MobaXterm
Write-Host "Installing MobaXterm..." -ForegroundColor Yellow
# Just after a lab starts, the Microsoft Store is often updating App Installer (winget), and winget
# then cannot start ("currently updating"). Wait for it, up to 6 minutes, instead of failing.
$wingetRan = $false
for ($try = 1; $try -le 12; $try++) {
    try {
        winget install Mobatek.MobaXterm --silent --accept-source-agreements --accept-package-agreements --source winget
        $wingetRan = $true; break
    } catch {
        if ("$_" -match 'currently updating|cannot be started|failed to run') {
            Write-Host "  winget is busy (the Store is updating it) - trying again in 30 s ($try/12)" -ForegroundColor DarkYellow
            Start-Sleep -Seconds 30
        } else { throw }
    }
}
if (-not $wingetRan) { Write-Warning 'winget was still being updated after 6 minutes. Run MobaXterm setup again in a few minutes.'; return }
if ($LASTEXITCODE -notin @(0, -1978335189)) {
    Write-Warning "winget exited with code $LASTEXITCODE"
}

# Launch MobaXterm briefly to generate MobaXterm.ini
Write-Host "Waiting for MobaXterm to initialise..." -ForegroundColor Yellow
$iniDir   = "$env:APPDATA\MobaXterm"
$iniPath  = "$iniDir\MobaXterm.ini"
$mobaPath = 'C:\Program Files (x86)\Mobatek\MobaXterm\MobaXterm.exe'

if ((Test-Path $mobaPath) -and -not (Test-Path $iniPath)) {
    Start-Process $mobaPath
    $timeout = 15
    while (-not (Test-Path $iniPath) -and $timeout -gt 0) {
        Start-Sleep 1; $timeout--
    }
    Stop-Process -Name MobaXterm -ErrorAction SilentlyContinue
    Start-Sleep 1
}

# Fetch and inject sessions
Write-Host "Importing sessions..." -ForegroundColor Yellow
$sessionsUrl = "https://raw.githubusercontent.com/Caminoltd/Lab-Start/main/tools/mobaxterm/MobaXterm-Sessions.mxtsessions"
$sessions = Invoke-RestMethod -Uri $sessionsUrl

if (Test-Path $iniPath) {
    $ini = Get-Content $iniPath -Raw
    $ini = ($ini -replace '(?s)\r?\n\[Bookmarks[^\]]*\].*', '').TrimEnd()
    $ini += "`r`n`r`n$sessions"
    Set-Content $iniPath $ini -NoNewline
} else {
    Set-Content $iniPath $sessions
}

Write-Host "Sessions imported successfully" -ForegroundColor Green
Write-Host "=== Done ===" -ForegroundColor Cyan
