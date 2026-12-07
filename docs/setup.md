# Setup Guide

Azure Portal walkthrough in build order. Replace `<prefix>` with your name, `<student-id>` with your own identifier, and use your own address space wherever the examples show `10.20.0.0/16`. Portal labels change from time to time, so match on the setting names.

| Part | Topic |
|---|---|
| 1 | [Resource groups](#part-1-resource-groups) |
| 2 | [Virtual networks](#part-2-virtual-networks) |
| 3 | [Certificates](#part-3-certificates) |
| 4 | [VPN gateway and P2S](#part-4-vpn-gateway-and-p2s) |
| 5 | [Storage account and file share](#part-5-storage-account-and-file-share) |
| 6 | [Private endpoint](#part-6-private-endpoint) |
| 7 | [VM in region 2](#part-7-vm-in-region-2) |
| 8 | [Connect the VPN](#part-8-connect-the-vpn) |
| 9 | [Map the file share](#part-9-map-the-file-share) |
| 10 | [Backup](#part-10-backup) |
| 11 | [Testing](#part-11-testing) |

Steps that have a PowerShell equivalent show it as an optional alternative to the GUI.

---

## Part 1: Resource Groups

1. Sign in to the [Azure Portal](https://portal.azure.com).
2. Open **Resource groups** and select **+ Create** twice:

| Resource group | Region (example) |
|---|---|
| `<prefix>-R1` | (US) East US |
| `<prefix>-R2` | (US) West US 2 |

PowerShell alternative:

```
PS> New-AzResourceGroup -Name "<prefix>-R1" -Location "eastus"
PS> New-AzResourceGroup -Name "<prefix>-R2" -Location "westus2"
```

---

## Part 2: Virtual Networks

Create both networks with your assigned space. Delete the default subnet and add the subnets below.

| VNet | Resource group | Address space | Subnets |
|---|---|---|---|
| `<prefix>-vnet1` | `<prefix>-R1` | `10.20.1.0/24` | `files` `10.20.1.0/26`, `GatewaySubnet` `10.20.1.64/27` |
| `<prefix>-vnet2` | `<prefix>-R2` | `10.20.2.0/24` | `vm` `10.20.2.0/26` |

> The gateway subnet must be named exactly `GatewaySubnet`.

---

## Part 3: Certificates

P2S uses certificate authentication: the gateway trusts a **root certificate** and each client presents a certificate issued by it.

1. On the VM you will use (or any Windows machine), run [scripts/create-p2s-certificates.ps1](../scripts/create-p2s-certificates.ps1) in PowerShell.
2. It creates the root and client certificates in the current user's store and exports the root **public** key as Base64 text. Keep that text for Part 4.
3. The client certificate must be installed on the machine that will connect. Creating it on the VM places it in the right store already.

---

## Part 4: VPN Gateway and P2S

1. Search for **Virtual network gateways** and select **+ Create**.
2. Enter the settings, then **Review + create → Create**:

| Setting | Value |
|---|---|
| Name | `<prefix>-vpngw` |
| Region | Same as `<prefix>-vnet1` |
| Gateway type | VPN |
| SKU | `VpnGw1` (if only the zone-redundant `VpnGw1AZ` is offered, use that) |
| VPN type | Route-based |
| Virtual network | `<prefix>-vnet1` |
| Public IP address | Create new: `<prefix>-vpngw-ip` (Standard, static) |
| Active-active | Disabled |

3. Wait for the deployment. This commonly takes **30 to 45 minutes**, so continue with Part 5 meanwhile.
4. Open the gateway, then **Settings → Point-to-site configuration → Configure now**:

| Setting | Value |
|---|---|
| Address pool | `172.16.201.0/24` |
| Tunnel type | IKEv2 and SSTP (SSL) |
| Authentication type | Azure certificate |
| Root certificate name | `P2SRootCert` |
| Public certificate data | the Base64 text from Part 3 (no header or footer lines) |

5. **Save**, then select **Download VPN client** and keep the package for Part 8.

---

## Part 5: Storage Account and File Share

1. Create a storage account in region 1:

| Setting | Value |
|---|---|
| Resource group | `<prefix>-R1` |
| Name | `<prefix>store` |
| Performance | Standard |
| Redundancy | Locally redundant (LRS) |
| Secure transfer required | Enabled |

2. Open the account, then **Data storage → File shares → + File share**. Name it `<prefix>share`.
3. Open the share and create two folders with **+ Add directory**: `<student-id>-Files` and `Restored_files`.
4. Upload a few dummy files into `<student-id>-Files`.

---

## Part 6: Private Endpoint

1. In the storage account open **Security + networking → Networking** and create a **private endpoint** named `<prefix>-pe-files` in `<prefix>-vnet1`, subnet `files`, target sub-resource **file**.
2. Let Azure create the private DNS zone `privatelink.file.core.windows.net` and link it to `<prefix>-vnet1`.
3. Under **Networking → Firewalls and virtual networks**, choose **Enabled from selected virtual networks and IP addresses**, add `<prefix>-vnet1`, and keep **Allow Azure services on the trusted services list** ticked so Azure Backup can still reach the share.
4. Note the private endpoint's IP address (it is in `10.20.1.0/26`). You need it in Part 9.

---

## Part 7: VM in Region 2

| Setting | Value |
|---|---|
| Resource group | `<prefix>-R2` |
| Name | `<prefix>-vm` |
| Region | Region 2 |
| Image | Windows Server 2022 Datacenter |
| Size | `Standard_B2s` |
| Virtual network / subnet | `<prefix>-vnet2` / `vm` |
| Inbound ports | RDP (3389), restricted to your own public IP in the network security group |

Use a strong password. Connect with Remote Desktop.

---

## Part 8: Connect the VPN

1. On the VM, make sure the client certificate from Part 3 is in **Current User → Personal**. If you created it elsewhere, export it with its private key and import it here.
2. Copy the VPN client package from Part 4 to the VM and run the installer for the VM's architecture from the `WindowsAmd64` folder.
3. Open **Settings → Network & Internet → VPN**, select the new connection (named after the VNet) and choose **Connect**.
4. Confirm the status is **Connected**, and that `ipconfig` shows an address from `172.16.201.0/24`.

> If you change the gateway or the address pool later, download and reinstall a fresh client package.

---

## Part 9: Map the File Share

1. Copy the storage account key from **Security + networking → Access keys**. Treat it like a password.
2. Run [scripts/mount-file-share.ps1](../scripts/mount-file-share.ps1) on the VM, passing the account name, share name, private endpoint IP and drive letter. It adds a `hosts` entry that points the share's normal name at the private endpoint IP, then maps the share and asks for the key at a hidden prompt.
3. Open the drive in File Explorer. You should see `<student-id>-Files` and `Restored_files`.

---

## Part 10: Backup

Follow [backup-and-restore.md](backup-and-restore.md).

---

## Part 11: Testing

1. On the region 2 VM, confirm the VPN shows **Connected** and the mapped drive opens.
2. Create a test file in `<student-id>-Files`, then run the scripted checks:

```
PS> .\scripts\verify-solution.ps1
```

3. Run a backup and restore the test file to `Restored_files`, then complete the checklist in [verification.md](verification.md).
