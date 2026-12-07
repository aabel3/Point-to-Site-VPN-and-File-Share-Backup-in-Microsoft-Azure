<#
create-p2s-certificates.ps1
Azure P2S VPN project: create the root and client certificates

Creates a self-signed root certificate and a client certificate signed by it, both in the
current user's personal store, then prints the root certificate's public data as Base64.
Paste that text into the gateway's Point-to-site configuration (Public certificate data).

Usage:   .\create-p2s-certificates.ps1 [RootName] [ClientName]
Example: .\create-p2s-certificates.ps1 P2SRootCert P2SClientCert

Run it on the machine that will connect to the VPN (the VM) so the client certificate is
already in the right store. Never share or commit the private keys.

Written by: Avraham Abel
#>

param(
    [Parameter(Position = 0)][string]$RootName = 'P2SRootCert',
    [Parameter(Position = 1)][string]$ClientName = 'P2SClientCert'
)

# --- Splash screen ---------------------------------------------------------
Write-Host ('#' * 50)
Write-Host "  Azure P2S VPN - Certificate creation"
Write-Host "  Root:   $RootName"
Write-Host "  Client: $ClientName"
Write-Host ('#' * 50)

# --- 1. Root certificate ---------------------------------------------------
Write-Host "`n1. Creating root certificate"
$root = New-SelfSignedCertificate -Type Custom -KeySpec Signature `
    -Subject "CN=$RootName" -KeyExportPolicy Exportable `
    -HashAlgorithm sha256 -KeyLength 2048 `
    -CertStoreLocation 'Cert:\CurrentUser\My' `
    -KeyUsageProperty Sign -KeyUsage CertSign
Write-Host "   [ OK ]   $($root.Subject)  ($($root.Thumbprint))"

# --- 2. Client certificate (signed by the root) ----------------------------
Write-Host "`n2. Creating client certificate"
$client = New-SelfSignedCertificate -Type Custom -DnsName $ClientName -KeySpec Signature `
    -Subject "CN=$ClientName" -KeyExportPolicy Exportable `
    -HashAlgorithm sha256 -KeyLength 2048 `
    -CertStoreLocation 'Cert:\CurrentUser\My' `
    -Signer $root -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.2')
Write-Host "   [ OK ]   $($client.Subject)  ($($client.Thumbprint))"

# --- 3. Root public data for the gateway -----------------------------------
Write-Host "`n3. Root certificate public data (paste into the gateway, no header or footer)"
Write-Host ([Convert]::ToBase64String($root.RawData))

Write-Host "`nDone. The client certificate is in Cert:\CurrentUser\My."
