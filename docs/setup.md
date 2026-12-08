# Setup Guide

Azure Portal walkthrough in build order. Replace `<prefix>` with your name, `<student-id>` with your own identifier, and use your own address space wherever the examples show `10.20.1.0/26` and `10.20.2.0/24`. Portal labels change from time to time, so match on the setting names.

| Part | Topic |
|---|---|
| 1 | [Resource groups and region 1 network](#part-1-resource-groups-and-region-1-network) |
| 2 | [VPN gateway](#part-2-vpn-gateway) |
| 3 | [Recovery Services vault and backup policy](#part-3-recovery-services-vault-and-backup-policy) |
| 4 | [Storage account and file share](#part-4-storage-account-and-file-share) |
| 5 | [Private endpoint (recommended)](#part-5-private-endpoint-recommended) |
| 6 | [VM in region 2](#part-6-vm-in-region-2) |
| 7 | [Point-to-site configuration](#part-7-point-to-site-configuration) |
| 8 | [Certificates](#part-8-certificates) |
| 9 | [Connect the VPN](#part-9-connect-the-vpn) |
| 10 | [Map the file share](#part-10-map-the-file-share) |
| 11 | [Testing](#part-11-testing) |

Steps that have a PowerShell equivalent show it as an optional alternative to the GUI. Every backup and restore action is done from the Azure Portal, never from the VM.

---

## Part 1: Resource Groups and Region 1 Network

1. Sign in to the [Azure Portal](https://portal.azure.com).
2. Open **Resource groups** and select **+ Create** twice:

| Resource group | Region |
|---|---|
| `<prefix>-R1` | East US |
| `<prefix>-R2` | West US |

PowerShell alternative:

```
PS> New-AzResourceGroup -Name "<prefix>-R1" -Location "eastus"
PS> New-AzResourceGroup -Name "<prefix>-R2" -Location "westus"
```

3. Create the region 1 virtual network:

| Setting | Value |
|---|---|
| Resource group | `<prefix>-R1` |
| Name | `<prefix>-VNet-R1` |
| Region | East US |
| Address space | your assigned `/26` (example `10.20.1.0/26`) |
| Subnet `GatewaySubnet` | a `/27` from that space (example `10.20.1.0/27`) |
| Subnet `files` | the remaining `/27` (example `10.20.1.32/27`), used by the private endpoint in Part 5 |

> The gateway subnet must be named exactly `GatewaySubnet`.

---

## Part 2: VPN Gateway

1. Search for **Virtual network gateways** and select **+ Create**.
2. Enter the settings, then **Review + create → Create**:

| Setting | Value |
|---|---|
| Name | `<prefix>-vpn-gateway-R1` |
| Region | East US |
| Gateway type | VPN |
| SKU | `VpnGw1AZ` |
| Generation | Generation1 |
| Virtual network | `<prefix>-VNet-R1` |
| Public IP address | Create new: `<prefix>-Public-IP-Address-R1` |
| Availability zone | Zone-redundant |
| Active-active mode | Disabled |

3. The deployment takes **30 to 45 minutes**. Continue with Part 3 while you wait.

---

## Part 3: Recovery Services Vault and Backup Policy

1. Search for **Recovery Services vaults** and select **+ Create**:

| Setting | Value |
|---|---|
| Resource group | `<prefix>-R1` |
| Name | `<prefix>-rsv-region1` |
| Region | East US (same region as the storage account) |

2. Open the vault, then **Backup policies → + Add**, choose **Azure File Share** and follow [backup-and-restore.md](backup-and-restore.md#create-the-backup-policy) to create `<prefix>-backup-policy`:

| Setting | Value |
|---|---|
| Frequency | Daily at 11:00 PM Eastern |
| Weekly retention | Every Friday at 11:00 PM, 3 weeks |
| Monthly retention | Last day of the month at 11:00 PM, 10 months |

---

## Part 4: Storage Account and File Share

1. Create a storage account:

| Setting | Value |
|---|---|
| Resource group | `<prefix>-R1` |
| Name | `<prefix>storageaccount` (storage names are lowercase letters and digits only) |
| Region | East US |
| Primary service | Azure Files |
| Performance / redundancy | Standard, locally redundant (LRS) |
| Secure transfer required | Enabled |

2. Open the account, then **Data storage → File shares → + File share**:

| Setting | Value |
|---|---|
| Name | `<prefix>-files` |
| Backup | Enable backup |
| Vault | `<prefix>-rsv-region1` |
| Backup policy | `<prefix>-backup-policy` |

3. Open the share and create two folders with **+ Add directory**: `<student-id>-Files` and `Restored_files`.

---

## Part 5: Private Endpoint (recommended)

This part keeps the share off the public internet, so the VPN tunnel is the only path to it. If your requirements do not ask for it, skip this part and use the **Connect** script from the share in Part 10 instead.

1. In the storage account open **Security + networking → Networking** and create a **private endpoint** named `<prefix>-pe-files` in `<prefix>-VNet-R1`, subnet `files`, target sub-resource **file**.
2. Let Azure create the private DNS zone `privatelink.file.core.windows.net` and link it to `<prefix>-VNet-R1`.
3. Under **Networking → Firewalls and virtual networks**, choose **Enabled from selected virtual networks and IP addresses**, add `<prefix>-VNet-R1`, and keep **Allow Azure services on the trusted services list** ticked so Azure Backup can still reach the share.
4. Note the private endpoint's IP address (it is in the `files` subnet). You need it in Part 10.

---

## Part 6: VM in Region 2

Create the region 2 network while creating the VM, then the VM itself:

| Setting | Value |
|---|---|
| Virtual network | `<prefix>-VNet-R2`, region West US |
| Subnet | `vnet2-subnet`, your assigned `/24` (example `10.20.2.0/24`) |
| Resource group | `<prefix>-R2` |
| Name | `<prefix>-West-US-VM` |
| Region | West US |
| Availability zone | None |
| Security type | Standard |
| Image | Windows 10 |
| Size | `Standard_D2s_v3` |
| Administrator username | `<prefix>` |
| Password | a strong password of your own; do not reuse one from the lab handout |
| OS disk | Standard SSD |
| Public IP | Yes |
| Inbound ports | RDP (3389), restricted to your own public IP in the network security group |

Connect with Remote Desktop once it is running.

---

## Part 7: Point-to-Site Configuration

When the gateway shows **Succeeded**, open it, then **Settings → Point-to-site configuration → Configure now**:

| Setting | Value |
|---|---|
| Address pool | your assigned `/28` (example `172.16.201.0/28`) |
| Tunnel type | IKEv2 and SSTP (SSL) |
| Authentication type | Azure certificate |
| Root certificate name | `P2SRootCert` |
| Public certificate data | the root certificate text from Part 8 (no `BEGIN` or `END` lines) |

Do the certificate step first, paste the text, then **Save**.

---

## Part 8: Certificates

P2S uses certificate authentication: the gateway trusts a **root certificate** and each client presents a certificate issued by it.

1. RDP into `<prefix>-West-US-VM` and open PowerShell as Administrator.
2. Run [scripts/create-p2s-certificates.ps1](../scripts/create-p2s-certificates.ps1). It creates the root and client certificates, installs them in the current user's store and saves files to `C:\VPNCerts\` (including `MyRootCert.pem`).
3. Open `C:\VPNCerts\MyRootCert.pem` and copy the text between the `BEGIN` and `END` lines (the script also prints it). Paste it as the **Public certificate data** in Part 7, then **Save**.

> Never commit or share the certificate files. Keep the private keys on the VM.

---

## Part 9: Connect the VPN

1. In the Azure Portal, open the gateway's **Point-to-site configuration** and select **Download VPN client**.
2. Copy the package to the VM, extract it and run the installer for the VM's architecture from the `WindowsAmd64` folder.
3. Open **Settings → Network & Internet → VPN**, select the new connection (named after the VNet) and choose **Connect**.
4. Confirm the status is **Connected**, and that `ipconfig` shows an address from your P2S pool.

> If you change the gateway or the address pool later, download and reinstall a fresh client package.

---

## Part 10: Map the File Share

1. Copy the storage account key from **Security + networking → Access keys**. Treat it like a password.
2. Run [scripts/mount-file-share.ps1](../scripts/mount-file-share.ps1) on the VM, passing the account name, share name, private endpoint IP and drive letter. It adds a `hosts` entry that points the share's normal name at the private endpoint IP, then maps the share and asks for the key at a hidden prompt.

   Without a private endpoint, open the share in the portal, select **Connect**, copy the PowerShell script shown and run it on the VM instead.

3. Open the drive (`Y:` or `Z:`) in File Explorer. You should see `<student-id>-Files` and `Restored_files`.

---

## Part 11: Testing

1. Make sure the VPN is connected on the VM.
2. Copy some random test files into the `<student-id>-Files` folder on the mapped drive, then run the scripted checks:

```
PS> .\scripts\verify-solution.ps1 <storage-account>.file.core.windows.net Z
```

3. In the Azure Portal, trigger a manual backup of the share from the Recovery Services vault.
4. Restore the backed-up files from the portal to the `Restored_files` folder, then complete the checklist in [verification.md](verification.md).

> All backup and restore actions are done from the Azure Portal, not from the VM.
