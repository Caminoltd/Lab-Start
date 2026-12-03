# Menu launcher for Set-PollSleep.ps1, for use with:
#     irm https://raw.githubusercontent.com/Caminoltd/Lab-Start/main/tools/pollsleep/start.ps1 | iex
# Run it on A-GUI. irm | iex cannot pass parameters, so this asks for the action and then downloads and runs
# Set-PollSleep.ps1 with it (always the newest version on GitHub). Everything runs inside one scriptblock, so
# nothing is left behind in your PowerShell session.
& {
    $url = 'https://raw.githubusercontent.com/Caminoltd/Lab-Start/main/tools/pollsleep/Set-PollSleep.ps1'
    $menu = [ordered]@{
        '1' = @('Check',        'Show poll sleep state and core load. Switches the admin shell from clish to bash if needed.')
        '2' = @('Enable',       'Turn poll sleep ON. Each gateway restarts, one at a time.')
        '3' = @('Disable',      'Turn poll sleep OFF (shipped default). Each gateway restarts, one at a time.')
        '4' = @('RestoreShell', 'Put the admin login shell back to clish on every gateway.')
    }

    Write-Host ''
    Write-Host '  UPPAK poll sleep - Check Point lab gateways' -ForegroundColor White
    Write-Host '  ----------------------------------------------' -ForegroundColor DarkGray
    foreach ($k in $menu.Keys) {
        Write-Host ("  {0}  {1,-13} {2}" -f $k, $menu[$k][0], $menu[$k][1])
    }
    Write-Host '  Q  Quit'
    Write-Host ''
    $choice = (Read-Host '  Choose').Trim()
    if (-not $menu.Contains($choice)) { Write-Host '  Nothing done.' -ForegroundColor Gray; return }
    $action = $menu[$choice][0]

    if ($action -in 'Enable', 'Disable') {
        $ok = Read-Host "  $action restarts the gateways one at a time (several minutes). Type Y to go ahead"
        if ($ok -notmatch '^[Yy]') { Write-Host '  Nothing done.' -ForegroundColor Gray; return }
    }

    try {
        $code = Invoke-RestMethod -Uri $url -UseBasicParsing
    }
    catch {
        Write-Host "  Could not download Set-PollSleep.ps1: $($_.Exception.Message)" -ForegroundColor Red
        return
    }
    $env:POLLSLEEP_MENU = '1'   # tells Set-PollSleep.ps1 to word its hints for the menu
    try {
        & ([scriptblock]::Create($code)) -Action $action
    }
    catch {
        Write-Host "  $($_.Exception.Message)" -ForegroundColor Red
    }
    finally {
        Remove-Item Env:\POLLSLEEP_MENU -ErrorAction SilentlyContinue
    }
}
