<#
verify-solution.ps1
Azure P2S VPN project: client-side verification

Run on the VM while the VPN is connected. Checks:
  1. The VPN connection is connected
  2. The share's name resolves to a private IP address
  3. TCP 445 to the share is reachable
  4. The drive is mapped and readable
  5. The SMB connection is encrypted
  6. A test file can be written and read back

Usage:   .\verify-solution.ps1 <share-host> [drive-letter]
Example: .\verify-solution.ps1 <prefix>storageaccount.file.core.windows.net Z

Written by: Avraham Abel
#>

param(
    [Parameter(Position = 0)][string]$ShareHost,
    [Parameter(Position = 1)][string]$Drive = 'Z'
)

if (-not $ShareHost) {
    Write-Host "Usage: .\verify-solution.ps1 <share-host> [drive-letter]"
    exit 2
}

$script:Pass = 0
$script:Fail = 0

function Check {
    param([string]$Name, [bool]$Ok)
    if ($Ok) { Write-Host "[ OK ]   $Name"; $script:Pass++ }
    else     { Write-Host "[FAIL]   $Name"; $script:Fail++ }
}

# --- Splash screen ---------------------------------------------------------
Write-Host ('#' * 50)
Write-Host "  Azure P2S VPN + Azure Files - Verification"
Write-Host "  Share host: $ShareHost"
Write-Host "  Drive:      ${Drive}:"
Write-Host ('#' * 50)

# --- 1. VPN ----------------------------------------------------------------
Write-Host "`n1. VPN connection"
$vpn = Get-VpnConnection -ErrorAction SilentlyContinue | Where-Object { $_.ConnectionStatus -eq 'Connected' }
Check "A VPN connection is Connected ($($vpn.Name))" ([bool]$vpn)

# --- 2. Name resolution ----------------------------------------------------
Write-Host "`n2. Name resolution"
$ip = ''
try { $ip = ([System.Net.Dns]::GetHostAddresses($ShareHost) | Select-Object -First 1).IPAddressToString } catch { }
$private = $ip -match '^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)'
Check "$ShareHost resolves to a private IP ($ip)" $private

# --- 3. SMB port -----------------------------------------------------------
Write-Host "`n3. SMB reachability"
$tcp = Test-NetConnection -ComputerName $ShareHost -Port 445 -WarningAction SilentlyContinue
Check "TCP 445 reachable on $ShareHost" ([bool]$tcp.TcpTestSucceeded)

# --- 4. Drive --------------------------------------------------------------
Write-Host "`n4. Mapped drive"
$mapped = Test-Path "${Drive}:\"
Check "${Drive}: is mapped and readable" $mapped

# --- 5. Encryption ---------------------------------------------------------
Write-Host "`n5. SMB encryption"
$smb = Get-SmbConnection -ErrorAction SilentlyContinue | Where-Object { $_.ServerName -like "$ShareHost*" }
Check "SMB connection is encrypted" ([bool]($smb | Where-Object { $_.Encrypted }))

# --- 6. Read and write -----------------------------------------------------
Write-Host "`n6. Read and write"
$testFile = "${Drive}:\verify-test.txt"
$ok = $false
try {
    Set-Content -Path $testFile -Value 'verify' -ErrorAction Stop
    $ok = ((Get-Content -Path $testFile -ErrorAction Stop) -eq 'verify')
    Remove-Item -Path $testFile -ErrorAction SilentlyContinue
} catch { }
Check "Test file written and read back on ${Drive}:" $ok

# --- Result ----------------------------------------------------------------
Write-Host "`nResult: $script:Pass passed, $script:Fail failed"
exit $script:Fail
