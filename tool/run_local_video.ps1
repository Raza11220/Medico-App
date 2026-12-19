[CmdletBinding(DefaultParameterSetName = 'Run')]
param(
    [string]$DeviceId,
    [Parameter(ParameterSetName = 'Check')][switch]$CheckOnly,
    [Parameter(ParameterSetName = 'Monitor')][switch]$Watch
)

$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    $sdk = (Get-Content android/local.properties | Where-Object { $_ -like 'sdk.dir=*' }) -replace '^sdk.dir=', ''
    $adb = Join-Path ($sdk.Replace('\\', '\').Replace('\:', ':')) 'platform-tools\adb.exe'
    $devices = @(foreach ($row in (& $adb devices)) {
        if ($row -match '^(\S+)\s+device(?:\s|$)') { $Matches[1] }
    })
    if (!$DeviceId -and $devices.Count -eq 1) { $DeviceId = $devices[0] }
    if (!$DeviceId -or $DeviceId -notin $devices) {
        throw 'Connect an authorized Android phone and specify -DeviceId if necessary.'
    }
    $endpoint = 'http://127.0.0.1:5001/medico-34a64/us-central1/getAgoraToken'
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $endpoint -Method Post -TimeoutSec 20 -ContentType 'application/json' -Body '{"data":{}}' | Out-Null
        throw 'Unexpected anonymous success.'
    } catch {
        # An anonymous request should reach the callable and be rejected.
        if ([int]$_.Exception.Response.StatusCode -ne 401) {
            throw 'Check the Functions emulator for medico-34a64 on port 5001 before starting video.'
        }
    }
    # Reconnect only the selected phone. Never replace another app's mapping.
    function Connect-MedicoVideoPort {
        param([string]$AdbPath, [string]$Serial)
        # Windows PowerShell reports adb's offline stderr as an error record.
        $ErrorActionPreference = 'Continue'
        $rules = @(& $AdbPath -s $Serial reverse --list 2>&1)
        if ($LASTEXITCODE) { return 'Waiting for the selected Android phone.' }
        if ($rules -match '^\S+\s+tcp:5001\s+tcp:5001\s*$') { return 'Ready' }
        if ($rules -match '^\S+\s+tcp:5001\s+') {
            return 'Port 5001 is mapped elsewhere. Check adb reverse --list.'
        }
        & $AdbPath -s $Serial reverse --no-rebind tcp:5001 tcp:5001 *> $null
        if ($LASTEXITCODE) { return 'Cannot forward port 5001. Check the USB connection.' }
        return 'Restored'
    }

    Write-Host "Functions emulator responding. Android device: $DeviceId"
    if ($Watch) { Write-Host 'Monitoring USB port 5001. Press Ctrl+C to stop.' }
    $previous = ''
    do {
        $state = Connect-MedicoVideoPort $adb $DeviceId
        if ($state -eq 'Restored') {
            Write-Host 'Restored USB port 5001. Retry the call if disconnected.'
        } elseif ($state -eq 'Ready') {
            if ($previous -ne 'Ready') { Write-Host 'USB port 5001 is ready.' }
        } elseif (!$Watch) {
            throw $state
        } elseif ($state -ne $previous) {
            Write-Warning $state
        }
        $previous = $state
        if ($Watch) { Start-Sleep -Seconds 3 }
    } while ($Watch)
    if (!$CheckOnly -and !$Watch) {
        & flutter run -d $DeviceId --debug --dart-define=FUNCTIONS_HOST=127.0.0.1
        if ($LASTEXITCODE) { throw 'Flutter run failed.' }
    }
} finally {
    Pop-Location
}
