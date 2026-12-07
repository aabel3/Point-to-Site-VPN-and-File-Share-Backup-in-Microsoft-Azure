# Troubleshooting

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| VPN client will not connect | Client certificate missing, or root certificate data pasted with header or footer lines | Check the client certificate is in **Current User → Personal**; re-paste the root Base64 text only |
| Connected, but no routes to VNet1 | Client package was downloaded before the pool or gateway changed | Download a new VPN client package and reinstall |
| P2S pool rejected | Pool overlaps a VNet range | Use a pool outside every VNet, for example `172.16.201.0/24` |
| `Port 445 is not reachable` | VPN not connected, or hosts entry missing | Connect the VPN and re-run `mount-file-share.ps1` |
| Share name resolves to a public IP | No hosts entry on the P2S client | Add `<private-ip> <account>.file.core.windows.net` to the hosts file |
| Access denied on mapping | Wrong key or user name | Use the account key and the user `Azure\<storage-account>` |
| Cannot reach the share from the portal or from Backup | Firewall blocks trusted services | Keep **Allow Azure services on the trusted services list** enabled on the storage account |
| Storage account not found when enabling backup | Vault is in a different region | Create the vault in the same region as the storage account |
| Backup item missing a weekly or monthly point | Policy retention rules not set, or not enough time has passed | Check the weekly and monthly retention in the policy; test with **Backup now** first |
| Restore does not appear in `Restored_files` | Wrong target share or folder | Re-run the restore with the alternate location set to your share and folder `Restored_files` |
| Gateway deployment seems stuck | Normal creation time | Wait up to 45 minutes |
| Cannot delete the vault | Backup data still present | Stop protection and delete the backup data first, then delete the vault |
