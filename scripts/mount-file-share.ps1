<#
mount-file-share.ps1
Azure P2S VPN project: map the Azure Files share to a drive letter over the VPN

A P2S VPN client does not use Azure's private DNS, so this script first points the share's
normal name at the private endpoint IP in the local hosts file, then maps the drive.
Run it in an elevated PowerShell on the VM while the VPN is connected. It asks for the
storage account key at a hidden prompt, so the key never appears in the command or in
the repository.

Usage:   .\mount-file-share.ps1 <storage-account> <share-name> <private-endpoint-ip> [drive-letter]
Example: .\mount-file-share.ps1 <prefix>storageaccount <prefix>-files 10.20.1.36 Z

Written by: Avraham Abel
#>

param(
    [Parameter(Position = 0)][string]$Account,
    [Parameter(Position = 1)][string]$Share,
    [Parameter(Position = 2)][string]$PrivateIp,
    [Parameter(Position = 3)][string]$Drive = 'Z'
)

if (-not ($Account -and $Share -and $PrivateIp)) {
    Write-Host "Usage: .\mount-file-share.ps1 <storage-account> <share-name> <private-endpoint-ip> [drive-letter]"
    exit 2
}

$hostName  = "$Account.file.core.windows.net"
$hostsFile = "$env:SystemRoot\System32\drivers\etc\hosts"

# --- Splash screen ---------------------------------------------------------
Write-Host ('#' * 50)
Write-Host "  Azure Files - Map share over the VPN"
Write-Host "  Share:  \\$hostName\$Share"
Write-Host "  Target: $PrivateIp   Drive: ${Drive}:"
Write-Host ('#' * 50)

# --- 1. Hosts entry --------------------------------------------------------
Write-Host "`n1. Hosts entry"
$already = Select-String -Path $hostsFile -Pattern ([regex]::Escape($hostName)) -Quiet
if (-not $already) {
    Add-Content -Path $hostsFile -Value "$PrivateIp $hostName"
    Write-Host "   [ OK ]   Added $PrivateIp $hostName"
} else {
    Write-Host "   [ OK ]   Entry already present (check that it uses $PrivateIp)"
}

# --- 2. Reachability -------------------------------------------------------
Write-Host "`n2. SMB reachability (TCP 445)"
$tcp = Test-NetConnection -ComputerName $hostName -Port 445 -WarningAction SilentlyContinue
if (-not $tcp.TcpTestSucceeded) {
    Write-Host "   [FAIL]   Port 445 is not reachable. Is the VPN connected?"
    exit 1
}
Write-Host "   [ OK ]   Port 445 reachable at $($tcp.RemoteAddress)"

# --- 3. Map the drive ------------------------------------------------------
Write-Host "`n3. Mapping the drive"
$secure = Read-Host -Prompt "Storage account key" -AsSecureString
$plain  = [System.Net.NetworkCredential]::new('', $secure).Password
cmdkey.exe /add:$hostName /user:"Azure\$Account" /pass:$plain | Out-Null
$cred = New-Object System.Management.Automation.PSCredential("Azure\$Account", $secure)
try {
    New-PSDrive -Name $Drive -PSProvider FileSystem -Root "\\$hostName\$Share" -Credential $cred -Persist -ErrorAction Stop | Out-Null
    Write-Host "   [ OK ]   ${Drive}: mapped to \\$hostName\$Share"
} catch {
    Write-Host "   [FAIL]   $($_.Exception.Message)"
    exit 1
}
