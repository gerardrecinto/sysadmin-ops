# Backup (NetWorker) runbook

Export savesets with mminfo using the fields client, saveset, savetime, level and sizeBytes, save as CSV, then run the audit. BAK-NO-SAVESET: confirm the client is in a protection group and nsrexecd runs. BAK-SIZE-DROP: read the savegrp log for open-file or permission errors.
