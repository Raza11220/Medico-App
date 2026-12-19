param([string]$DeviceId, [switch]$CheckOnly)

$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
$created = $false
try {
    $sdk = (Get-Content android/local.properties | Where-Object { $_ -like 'sdk.dir=*' }) -replace '^sdk.dir=', ''
    $adb = Join-Path ($sdk.Replace('\\', '\').Replace('\:', ':')) 'platform-tools\adb.exe'
    $models = Invoke-RestMethod -Uri 'http://127.0.0.1:11434/api/tags' -TimeoutSec 10
    if ($models.models.name -notcontains 'qwen3.5:4b') {
        throw 'Start Ollama and install qwen3.5:4b before running this test.'
    }
    $rows = @(& $adb devices -l)
    if ($LASTEXITCODE) { throw 'ADB could not list Android devices.' }
    $devices = @(foreach ($row in $rows) {
        if ($row -match '^(\S+)\s+device(?:\s|$)') { $Matches[1] }
    })
    if (!$DeviceId -and $devices.Count -eq 1) { $DeviceId = $devices[0] }
    if (!$DeviceId -or $DeviceId -notin $devices) {
        $rows | Write-Host
        if ($rows -match '^\S+\s+unauthorized\b') {
            throw 'Unlock the phone and accept Allow USB debugging for this computer. Then retry.'
        }
        if ($rows -match '^\S+\s+offline\b') {
            throw 'Android device offline. Reconnect the USB cable and retry.'
        }
        if (!$devices.Count) {
            throw 'ADB sees no phone. Connect a USB data cable, select File transfer and enable USB debugging.'
        }
        throw "Choose a connected device with -DeviceId. Available IDs: $($devices -join ', ')"
    }
    $rules = & $adb -s $DeviceId reverse --list
    if ($LASTEXITCODE) { throw 'Unable to inspect USB forwarding.' }
    if (!($rules -match '^\S+\s+tcp:11434\s+tcp:11434\s*$')) {
        & $adb -s $DeviceId reverse --no-rebind tcp:11434 tcp:11434
        if ($LASTEXITCODE) { throw 'Could not forward port 11434. Check existing adb reverse mappings.' }
        $created = $true
    }
    Write-Host "Local AI ready for $DeviceId"
    if (!$CheckOnly) {
        & flutter run -d $DeviceId --debug --dart-define=MEDICO_LOCAL_AI=true
        if ($LASTEXITCODE) { throw 'Flutter run failed.' }
    }
} finally {
    if ($created) { & $adb -s $DeviceId reverse --remove tcp:11434 }
    Pop-Location
}
