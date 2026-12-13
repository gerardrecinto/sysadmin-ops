SET NOCOUNT ON;
-- Databases with no full backup in 7 days, and FULL-recovery databases with no log backup in 24 hours.
SELECT 'SQL-NO-FULL-BACKUP|' + d.name + '|' +
       COALESCE('Last full backup ' + CONVERT(varchar(16), MAX(b.backup_finish_date), 120), 'No full backup recorded in msdb.')
FROM sys.databases d
LEFT JOIN msdb.dbo.backupset b ON b.database_name = d.name AND b.type = 'D'
WHERE d.database_id > 4 AND d.state_desc = 'ONLINE'
GROUP BY d.name
HAVING MAX(b.backup_finish_date) IS NULL OR MAX(b.backup_finish_date) < DATEADD(day, -7, GETDATE());

SELECT 'SQL-NO-LOG-BACKUP|' + d.name + '|FULL recovery but no log backup in 24 hours, so the log cannot truncate.'
FROM sys.databases d
LEFT JOIN msdb.dbo.backupset b ON b.database_name = d.name AND b.type = 'L'
WHERE d.database_id > 4 AND d.recovery_model_desc = 'FULL' AND d.state_desc = 'ONLINE'
GROUP BY d.name
HAVING MAX(b.backup_finish_date) IS NULL OR MAX(b.backup_finish_date) < DATEADD(hour, -24, GETDATE());
