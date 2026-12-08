# Verification

## Checklist

| # | Check | How | Expected |
|---|-------|-----|----------|
| 1 | Resource groups | Portal → Resource groups | `<prefix>-R1` and `<prefix>-R2` in two regions |
| 2 | Names | Portal → each resource | Names follow [topology.md](topology.md) and start with `<prefix>` |
| 3 | Gateway ready | VPN gateway → Overview | Status **Succeeded**, SKU `VpnGw1AZ`, Generation1 |
| 4 | P2S configured | Gateway → Point-to-site configuration | Your `/28` pool, certificate auth, IKEv2 and SSTP, root certificate listed |
| 5 | VPN connected at both ends | VM → Settings → VPN; gateway → Point-to-site sessions | **Connected** on the VM, the session listed on the gateway |
| 6 | Private access | `nslookup` / `verify-solution.ps1` | Share name resolves to the private endpoint IP |
| 7 | Share mapped | File Explorer on the VM | Drive (`Y:` or `Z:`) shows `<student-id>-Files` and `Restored_files` |
| 8 | Encrypted | `Get-SmbConnection` | `Encrypted : True`, dialect 3.x; tunnel is IKEv2 or SSTP |
| 9 | Policy | Vault → Backup policies | Daily 11:00 PM Eastern, weekly (Friday) 3 weeks, monthly (last day) 10 months |
| 10 | Manual backup | Vault → Backup now | Backup job **Completed** |
| 11 | Restore | Vault → File recovery → alternate location | Restore job **Completed**, files in `Restored_files` |

## Scripted check on the VM

```
PS> .\verify-solution.ps1 <storage-account>.file.core.windows.net Z

##################################################
  Azure P2S VPN + Azure Files - Verification
##################################################

1. VPN connection
[ OK ]   A VPN connection is Connected
2. Name resolution
[ OK ]   <storage-account>.file.core.windows.net resolves to a private IP (10.20.1.4)
3. SMB reachability
[ OK ]   TCP 445 reachable
4. Mapped drive
[ OK ]   Z: is mapped and readable
5. SMB encryption
[ OK ]   SMB connection is encrypted
6. Read and write
[ OK ]   Test file written and read back on Z:

Result: 6 passed, 0 failed
```

## End-to-end test

1. Connect the VPN on the VM.
2. Copy random files into `Z:\<student-id>-Files`.
3. In the vault, run **Backup now** and wait for the job to complete.
4. Restore the files to `Restored_files` ([backup-and-restore.md](backup-and-restore.md)).
5. Compare the restored files with the originals.

## What to show when you present it

- The two resource groups and the naming prefix
- The VNets, subnets and address space
- The VPN gateway SKU, the P2S settings and how the certificates were created
- The VPN connected on both ends: the VM's status and the gateway's session list
- The mapped drive and the encryption check
- The backup policy settings and the manual backup and restore
