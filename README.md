# Point-to-Site VPN and File Share Backup in Microsoft Azure

A hands-on **Microsoft Azure** project that protects remote employees' files with a secure connection and a scheduled backup. A **point-to-site (P2S) VPN gateway** in one region gives a VM in a second region an encrypted tunnel to an **Azure Files** share. The share is reached through a **private endpoint**, mapped to a drive letter, and protected by **Azure Backup** from a Recovery Services vault with weekly and monthly retention. Backups and restores are managed centrally in the Azure portal, with nothing configured on the VM.

![Platform](https://img.shields.io/badge/Platform-Microsoft%20Azure-0078D4)
![Networking](https://img.shields.io/badge/Networking-P2S%20VPN%20and%20Private%20Endpoint-2E7D32)
![Backup](https://img.shields.io/badge/Backup-Azure%20Backup%20and%20Azure%20Files-5C2D91)

**Last updated:** December 7, 2026

---

## 📚 Project Objectives

- Build two regions, each with its own resource group and virtual network, using non-overlapping address space
- Deploy a route-based VPN gateway and configure **P2S** access with certificate authentication
- Create an Azure Files share with a private endpoint so it is reachable only over the tunnel
- Connect a VM in the second region to the gateway and map the share to a drive letter
- Create a backup policy: a daily 11:00 PM snapshot with **3-week weekly** and **10-month monthly** retention
- Run a manual backup, delete or change files, and restore them from the portal into a `Restored_files` folder
- Show that the connection is encrypted end to end

---

## 🗺️ Network Topology

[![Architecture](docs/images/topology.svg)](docs/images/topology.svg)

---

## 📂 Repository Layout

```
Point-to-Site-VPN-and-File-Share-Backup-in-Microsoft-Azure/
├── README.md
├── .gitignore
├── demo/
│   └── README.md                     # demo script; place the recording here
├── docs/
│   ├── images/topology.svg
│   ├── topology.md               # resources, addressing, SKUs and naming
│   ├── setup.md                  # full portal walkthrough (Parts 1-11)
│   ├── backup-and-restore.md     # policy, manual backup and restore
│   ├── verification.md           # tests and final checklist
│   └── troubleshooting.md
└── scripts/
    ├── create-p2s-certificates.ps1   # root and client certificates for the VPN
    ├── mount-file-share.ps1          # hosts entry + drive mapping on the VM
    └── verify-solution.ps1           # VPN, share and encryption checks on the VM
```

---

## 🧰 Requirements

- An Azure subscription that can create VPN gateways, storage accounts, VMs and Recovery Services vaults
- An address block to split across two VNets (the docs use `10.20.0.0/16` as an example; use your own)
- Two regions of your choice (the docs use **East US** and **West US 2** as examples)
- A Windows VM in region 2 with PowerShell 5.1 or later
- A browser for the Azure Portal

---

## ⚙️ Setup

The full click-by-click walkthrough is in [docs/setup.md](docs/setup.md). The build order is:

1. **Resource groups:** `<prefix>-R1` (region 1) and `<prefix>-R2` (region 2), where `<prefix>` is your name.
2. **Virtual networks:** `<prefix>-vnet1` in region 1 (subnets `files` and `GatewaySubnet`) and `<prefix>-vnet2` in region 2 (subnet `vm`).
3. **Certificates:** create a root certificate and a client certificate signed by it ([scripts/create-p2s-certificates.ps1](scripts/create-p2s-certificates.ps1)):

   ```
   PS> .\create-p2s-certificates.ps1
   ```

4. **VPN gateway:** create `<prefix>-vpngw` (route-based, `VpnGw1`) and configure P2S with the root certificate. This takes 30 to 45 minutes, so start it early.
5. **Storage:** create the storage account and file share, add the folders, and attach a private endpoint in `files`.
6. **VM:** create `<prefix>-vm` in region 2, install the VPN client package and the client certificate, and connect.
7. **Map the share:** run [scripts/mount-file-share.ps1](scripts/mount-file-share.ps1) on the VM.
8. **Backup:** create a Recovery Services vault in region 1, a backup policy and enable protection ([docs/backup-and-restore.md](docs/backup-and-restore.md)).

---

## 🖥️ Configuration

Key settings (full tables are in [docs/topology.md](docs/topology.md)):

| Component | Name | Setting |
|---|---|---|
| Resource groups | `<prefix>-R1`, `<prefix>-R2` | Region 1 and region 2 |
| VNet 1 | `<prefix>-vnet1` | `10.20.1.0/24`: `files` `/26`, `GatewaySubnet` `/27` |
| VNet 2 | `<prefix>-vnet2` | `10.20.2.0/24`: `vm` `/26` |
| VPN gateway | `<prefix>-vpngw` | Route-based, `VpnGw1`, active-passive, standard public IP |
| P2S | address pool `172.16.201.0/24` | Certificate authentication, IKEv2 and SSTP |
| Storage account | `<prefix>store` | Standard, secure transfer required, private endpoint |
| File share | `<prefix>share` | Folders `<student-id>-Files` and `Restored_files` |
| Vault | `<prefix>-rsv` | Recovery Services vault in **region 1** |
| Backup policy | `<prefix>-files-policy` | Daily 11:00 PM, weekly 3 weeks, monthly 10 months |

---

## ✅ Usage & Verification

**On the VM (with the VPN connected):**

```
PS> Get-SmbConnection | Format-List ServerName,Dialect,Encrypted
ServerName : <storage-account>.file.core.windows.net
Dialect    : 3.1.1
Encrypted  : True
```

Or run the scripted check:

```
PS> .\verify-solution.ps1 <storage-account>.file.core.windows.net Z
Result: 6 passed, 0 failed
```

**In the Azure Portal:** run a **Backup now** on the file share, check that the job completes, then restore the files into `Restored_files` and confirm they appear. The full checklist is in [docs/verification.md](docs/verification.md).

---

## 🔍 How It Works

1. **Tunnel** – the VM runs a P2S VPN client with a client certificate. The gateway checks it against the root certificate you uploaded and assigns the VM an address from the P2S pool.
2. **Private access** – the storage account has a private endpoint in VNet1. Traffic to the share goes through the tunnel to that private IP instead of the public endpoint.
3. **Name resolution** – a P2S client does not use Azure's private DNS, so the script adds a `hosts` entry that points the share's normal name at the private endpoint IP.
4. **Encryption** – the tunnel is encrypted (IKEv2 or SSTP) and SMB 3 encrypts the share traffic as well.
5. **Backup** – Azure Backup takes snapshots of the share on the schedule in the policy. Weekly and monthly retention rules keep selected snapshots for 3 weeks and 10 months.
6. **Restore** – a restore is started from the vault in the portal and writes the chosen files to an alternate folder, so the original data stays untouched.

---

## 🎬 Demo

A walkthrough of the finished environment is recorded from the script in [demo/README.md](demo/README.md). Add the recording to that folder (for example `demo/p2s-file-share-backup-demo.mp4`) and link it here.

---

## 💰 Cost & Cleanup

- The **VPN gateway** bills hourly and takes a long time to create. Delete it as soon as you finish testing.
- The VM, storage, private endpoint and vault also bill. Stop (deallocate) the VM between sessions.
- Review and finish your recording or screenshots first, then delete both resource groups `<prefix>-R1` and `<prefix>-R2`. Delete the vault's backup data first if the vault refuses to delete.

---

## 🔐 Security Notes

This is a lab build. A few settings are deliberate shortcuts and should not be copied into production:

- The VPN gateway uses a self-signed root certificate. In production, use a certificate from your own PKI.
- One VM, one share and one vault are deployed, so there is no redundancy.

Handling secrets:

- Never commit certificates, private keys, storage account keys or VPN client packages. The `.gitignore` excludes `.cer`, `.p12` and client packages.
- Use a long random password for the VM and store the storage account key only in a password manager.
- Restrict RDP to your own public IP, or use Azure Bastion instead of a public RDP rule.
- Keep **Secure transfer required** on and leave public access to the storage account limited to selected networks.

---

## 📖 References

- [Point-to-site VPN for Azure Files on Windows](https://learn.microsoft.com/en-us/azure/storage/files/storage-files-configure-p2s-vpn-windows)
- [Azure Files networking considerations](https://learn.microsoft.com/en-us/azure/storage/files/storage-files-networking-overview)
- [Configure DNS forwarding for Azure Files](https://learn.microsoft.com/en-us/azure/storage/files/storage-files-networking-dns)
- [About Azure file share backup](https://learn.microsoft.com/en-us/azure/backup/azure-file-share-backup-overview)
- [Manage Azure file share backups](https://learn.microsoft.com/en-us/azure/backup/manage-afs-backup)
- [Restore Azure file shares](https://learn.microsoft.com/en-us/azure/backup/restore-afs)
- [Azure VPN Gateway documentation](https://learn.microsoft.com/en-us/azure/vpn-gateway/)
