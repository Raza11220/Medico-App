param(
    [string]$Address,
    [ValidateRange(1024, 65535)][int]$Port = 8080,
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    $addresses = @(foreach ($adapter in [Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()) {
        if ($adapter.OperationalStatus -ne 'Up') { continue }
        if ($adapter.NetworkInterfaceType -notin @('Wireless80211', 'Ethernet')) { continue }
        $properties = $adapter.GetIPProperties()
        if (!$properties.GatewayAddresses.Count) { continue }
        foreach ($entry in $properties.UnicastAddresses) {
            $ip = $entry.Address.IPAddressToString
            if ($ip -match '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)') { $ip }
        }
    })
    if (!$Address -and $addresses.Count -eq 1) { $Address = $addresses[0] }
    if (!$Address -or $Address -notin $addresses) {
        throw "Connect to a private Wi-Fi network and specify -Address with the laptop IP. Available addresses: $($addresses -join ', ')"
    }
    Write-Host "Open http://${Address}:$Port on this PC and in iPhone Safari after Flutter starts."
    Write-Host 'HTTP demo only. Use a trusted private network, disposable test accounts and fictional data.'
    if (!$CheckOnly) {
        & flutter run -d web-server --release --web-hostname $Address --web-port $Port
        if ($LASTEXITCODE) { throw 'Flutter web server failed to start.' }
    }
} finally {
    Pop-Location
}
