[CmdletBinding()]
param(
    [string]$DeviceId,
    [switch]$CopyOnly,
    [switch]$VerifyOnly
)
$ErrorActionPreference = 'Stop'
if ($CopyOnly -and $VerifyOnly) { throw 'Choose either -CopyOnly or -VerifyOnly.' }
$root = Split-Path -Parent $PSScriptRoot
$apk = Join-Path $root 'build\app\outputs\flutter-apk\app-release.apk'
if (!(Test-Path -LiteralPath $apk)) { throw 'Build the signed release APK first.' }
$properties = Join-Path $root 'android\local.properties'
$sdk = if (Test-Path $properties) {
    $setting = Select-String -LiteralPath $properties -Pattern '^sdk\.dir=(.+)$' | Select-Object -First 1
    if ($setting) { $setting.Matches[0].Groups[1].Value.Replace('\\','\').Replace('\:',':') }
}
$adb = foreach ($dir in @($sdk, $env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, "$env:LOCALAPPDATA\Android\Sdk")) {
    if (!$dir) { continue }
    $candidate = Join-Path $dir 'platform-tools\adb.exe'
    if (Test-Path -LiteralPath $candidate) { $candidate; break }
}
if (!$adb) { $adb = (Get-Command adb.exe -ErrorAction Stop).Source }
$devices = @(& $adb devices | ForEach-Object { if ($_ -match '^(\S+)\s+device$') { $Matches[1] } })
if (!$DeviceId -and $devices.Count -eq 1) { $DeviceId = $devices[0] }
if (!$DeviceId -or $DeviceId -notin $devices) {
    throw "Authorize USB debugging and select one phone with -DeviceId. Available devices: $devices"
}
$hash = (Get-FileHash -LiteralPath $apk -Algorithm SHA256).Hash
if ($CopyOnly) {
    $remote = "/sdcard/Download/Medico-$($hash.Substring(0,8)).apk"
    & $adb -s $DeviceId push $apk $remote
    if ($LASTEXITCODE) { throw 'Copy failed.' }
} else {
    if (!$VerifyOnly) {
        & $adb -s $DeviceId install -r $apk
        if ($LASTEXITCODE) { throw 'Install failed. Review the ADB error or use -CopyOnly for manual installation.' }
    }
    $package = & $adb -s $DeviceId shell pm path com.medico.medico | Select-Object -First 1
    if ($package -notmatch '^package:(/[a-zA-Z0-9_./=+~-]+/base\.apk)$') { throw 'Medico base APK not found.' }
    $remote = $Matches[1]
}
$digest = & $adb -s $DeviceId shell sha256sum $remote
if ($LASTEXITCODE -or "$digest" -notmatch "^$hash\s") { throw 'Unable to verify the device APK against this build.' }
if ($CopyOnly) { Write-Host "Copy verified. Open $remote on the phone to install." }
else { Write-Host "Installed APK verified on $DeviceId. SHA-256 $hash" }
