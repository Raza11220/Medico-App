[CmdletBinding()]
param(
    [string]$Store = (Join-Path $HOME '.medico\medico-release.p12'),
    [switch]$CreateKey,
    [switch]$Arm64Only
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$Store = [IO.Path]::GetFullPath($Store)
$keytool = Join-Path $env:JAVA_HOME 'bin\keytool.exe'
if (!(Test-Path -LiteralPath $keytool)) { throw 'Set JAVA_HOME to your JDK folder.' }
$sdk = $env:ANDROID_HOME
$properties = Join-Path $root 'android\local.properties'
if (!$sdk -and (Test-Path -LiteralPath $properties)) {
    $setting = Select-String -LiteralPath $properties -Pattern '^sdk\.dir=(.+)$' | Select-Object -First 1
    if ($setting) { $sdk = $setting.Matches[0].Groups[1].Value.Replace('\\','\').Replace('\:',':') }
}
if (!$sdk) { $sdk = Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$signer = Get-ChildItem (Join-Path $sdk 'build-tools\*\apksigner.bat') |
    Sort-Object { [version]($_.Directory.Name -split '-')[0] } -Descending |
    Select-Object -First 1
if (!$signer) { throw 'Install Android SDK Build Tools.' }
if (!(Test-Path -LiteralPath $Store) -and !$CreateKey) {
    throw 'Key missing. Restore your original key or use -CreateKey for the first release.'
}

$previousStore = $env:MEDICO_RELEASE_STORE
$previousPassword = $env:MEDICO_RELEASE_PASSWORD
$previousTemp = $env:TEMP
$previousTmp = $env:TMP
Push-Location $root
try {
    # Use the project drive for temporary build files, including Flutter AOT.
    $buildTemp = Join-Path $root 'build\release-temp'
    New-Item -ItemType Directory -Force -Path $buildTemp | Out-Null
    $env:TEMP = $buildTemp
    $env:TMP = $buildTemp
    $systemDisk = [IO.DriveInfo]::new($env:SystemDrive + '\')
    if ($systemDisk.AvailableFreeSpace -lt 2GB) {
        Write-Warning "Low space on $env:SystemDrive. Free several GB for Windows and paging before building."
    }
    try {
        $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    } catch {
        # Memory reporting is optional on systems with restricted CIM access.
        $os = $null
    }
    if ($os -and $os.FreeVirtualMemory) {
        $available = [math]::Round($os.FreeVirtualMemory / 1MB, 1)
        Write-Host "Available virtual memory: $available GB"
        if ($available -lt 4) {
            Write-Warning 'Memory is low. Close unused apps or restart Windows before retrying if the build fails.'
        }
    }
    if (!(Test-Path -LiteralPath $Store)) {
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Store) | Out-Null
        Write-Host "Creating private key at $Store. Save the password and back up this file."
        & $keytool -genkeypair -keystore $Store -storetype PKCS12 -alias medico -keyalg RSA -keysize 3072 -validity 10000 -dname 'CN=Medico Android'
        if ($LASTEXITCODE -ne 0) { throw 'Key creation failed.' }
    }
    $secret = Read-Host 'Enter the signing password for this build' -AsSecureString
    $env:MEDICO_RELEASE_STORE = $Store
    $env:MEDICO_RELEASE_PASSWORD = [Net.NetworkCredential]::new('', $secret).Password
    & $keytool -list -keystore $Store -alias medico -storepass:env MEDICO_RELEASE_PASSWORD | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Check the key and password.' }
    $buildArgs = @('build', 'apk', '--release')
    if ($Arm64Only) {
        Write-Host 'Building for ARM64 Android phones only.'
        $buildArgs += '--target-platform=android-arm64'
    }
    & flutter @buildArgs
    if ($LASTEXITCODE -ne 0) { throw 'Flutter release build failed.' }
    $apk = Join-Path $root 'build\app\outputs\flutter-apk\app-release.apk'
    & $signer.FullName verify --print-certs $apk
    if ($LASTEXITCODE -ne 0) { throw 'APK signature verification failed.' }
    Write-Host "Verified APK at $apk"
    Get-FileHash -Algorithm SHA256 -LiteralPath $apk
} finally {
    $env:TEMP = $previousTemp
    $env:TMP = $previousTmp
    $env:MEDICO_RELEASE_PASSWORD = $previousPassword
    $env:MEDICO_RELEASE_STORE = $previousStore
    if ($secret) { $secret.Dispose() }
    Pop-Location
}
