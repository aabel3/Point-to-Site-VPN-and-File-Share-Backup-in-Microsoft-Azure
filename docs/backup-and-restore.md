# Backup and Restore

All backup and restore work is done in the Azure portal from the Recovery Services vault. Nothing is installed or scheduled on the VM.

## Create the vault

| Setting | Value |
|---|---|
| Name | `<prefix>-rsv-region1` |
| Resource group | `<prefix>-R1` |
| Region | East US (the vault must be in the same region as the storage account) |

## Create the backup policy

Azure Files backup policies offer a **daily** or **hourly** schedule. Weekly and monthly backups are made by keeping selected daily snapshots longer, using the **weekly** and **monthly** retention rules.

1. In the vault, open **Backup policies → + Add**, choose **Azure File Share** and name it `<prefix>-backup-policy`.
2. Keep the **Snapshot** backup tier.
3. **Backup schedule:** frequency **Daily**, time **11:00 PM**, time zone **Eastern**.
4. **Retention range:**

| Retention | Setting |
|---|---|
| Daily | Keep short (for example 1 day). It only needs to exist so the weekly and monthly points can be selected from it |
| Weekly | Every **Friday** at 11:00 PM, keep for **3 weeks** |
| Monthly | Day based, **Last date** of the month at 11:00 PM, keep for **10 months** |
| Yearly | Off |

5. **Create**.

> The weekly rule keeps the Friday snapshot for 3 weeks. The monthly rule keeps the last-day snapshot for 10 months.

## Enable protection

1. In the vault choose **Backup**, workload **Azure Files (Azure Storage)**, and select the storage account `<prefix>storageaccount`.
2. Select the file share `<prefix>-files` and the policy `<prefix>-backup-policy`, then **Enable backup**. (If you enabled backup when creating the share, confirm it is listed under **Backup items**.)

## Manual backup (test)

1. On the VM, with the VPN connected, copy some random test files into `Z:\<student-id>-Files`.
2. In the vault open **Backup items → Azure Storage (Azure Files)**, select the share and choose **Backup now**.
3. Wait for the job under **Backup jobs** to show **Completed**.

## Restore (test)

Restore the files to the `Restored_files` folder in the same share, leaving the originals untouched.

1. In the vault open the backed-up share and choose **File recovery** (item-level restore).
2. Select the recovery point you just created.
3. Set the recovery location to **Alternate location**, choose the storage account and share, and enter `Restored_files` as the target folder.
4. Use **Add File** to pick the files or folders to restore, then **Restore**.
5. Check the job under **Backup jobs**, then confirm the files appear in `Z:\Restored_files`.

Restoring a whole share to an alternate location is also available, but it targets a separate file share.
