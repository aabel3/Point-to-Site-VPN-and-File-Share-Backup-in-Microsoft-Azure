# Backup and Restore

All backup and restore work is done in the Azure portal from the Recovery Services vault. Nothing is installed or scheduled on the VM.

## Create the vault

| Setting | Value |
|---|---|
| Name | `<prefix>-rsv` |
| Resource group | `<prefix>-R1` |
| Region | Region 1 (the vault must be in the same region as the storage account) |

## Create the backup policy

Azure Files backup policies offer a **daily** or **hourly** schedule. Weekly and monthly backups are made by keeping selected daily snapshots longer, using the **weekly** and **monthly** retention rules.

1. In the vault, open **Backup policies → + Add**, choose **Azure File Share** and name it `<prefix>-files-policy`.
2. Keep the **Snapshot** backup tier.
3. **Backup schedule:** frequency **Daily**, time **11:00 PM**, and your own time zone.
4. **Retention range:**

| Retention | Setting |
|---|---|
| Daily | Keep short (for example 1 day). It only needs to exist so the weekly and monthly points can be selected from it |
| Weekly | Day: the day your requirements name for the weekly backup (the example is Friday), 11:00 PM, keep for **3 weeks** |
| Monthly | Day based, **Last date** of the month, keep for **10 months** |
| Yearly | Off |

5. **Create**.

> The weekly rule keeps the snapshot taken on the chosen weekday for 3 weeks. The monthly rule keeps the last-day snapshot for 10 months. If your requirements say the weekly backup must be on a different day, change the weekly retention day.

## Enable protection

1. In the vault choose **Backup**, workload **Azure Files (Azure Storage)**, and select the storage account `<prefix>store`.
2. Select the file share `<prefix>share` and the policy `<prefix>-files-policy`, then **Enable backup**.

## Manual backup (test)

1. On the VM, with the VPN connected, copy some random files into `Z:\<student-id>-Files`.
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
