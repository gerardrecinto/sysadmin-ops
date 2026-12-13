-- Test fixture: three databases with known faults. Used by CI and scripts/run-sql-checks.sh.
SET NOCOUNT ON;
IF DB_ID('Ledger') IS NULL CREATE DATABASE Ledger;
IF DB_ID('Reports') IS NULL CREATE DATABASE Reports;
IF DB_ID('Healthy') IS NULL CREATE DATABASE Healthy;
ALTER DATABASE Ledger SET RECOVERY FULL;
ALTER DATABASE Reports SET RECOVERY SIMPLE;
ALTER DATABASE Healthy SET RECOVERY SIMPLE;
ALTER DATABASE Reports MODIFY FILE (NAME = Reports, FILEGROWTH = 10%);
GO
-- Healthy gets a fresh full backup, so only Ledger and Reports are flagged.
BACKUP DATABASE Healthy TO DISK = '/var/opt/mssql/data/Healthy.bak' WITH INIT, FORMAT;
GO
USE Ledger;
IF EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'ghost') DROP USER ghost;
IF EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'ghost') DROP LOGIN ghost;
CREATE LOGIN ghost WITH PASSWORD = 'Zx9!kLm2#Qw';
CREATE USER ghost FOR LOGIN ghost;
DROP LOGIN ghost;
GO
USE Ledger;
IF OBJECT_ID('dbo.entries') IS NULL
BEGIN
  CREATE TABLE dbo.entries (id uniqueidentifier NOT NULL DEFAULT NEWID() PRIMARY KEY CLUSTERED, pad char(200) NOT NULL DEFAULT 'x');
  DECLARE @i int = 0;
  WHILE @i < 40 BEGIN
    INSERT INTO dbo.entries (pad) SELECT TOP (1500) 'x' FROM sys.all_objects a CROSS JOIN sys.all_objects b;
    SET @i += 1;
  END
END
GO
USE msdb;
IF NOT EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = 'nightly-index-rebuild')
BEGIN
  EXEC dbo.sp_add_job @job_name = 'nightly-index-rebuild';
END
DECLARE @id uniqueidentifier = (SELECT job_id FROM msdb.dbo.sysjobs WHERE name = 'nightly-index-rebuild');
DECLARE @d int = CONVERT(int, CONVERT(char(8), GETDATE(), 112));
DELETE FROM msdb.dbo.sysjobhistory WHERE job_id = @id;
INSERT INTO msdb.dbo.sysjobhistory (job_id, step_id, step_name, run_status, run_date, run_time, run_duration, message, sql_message_id, sql_severity, operator_id_emailed, operator_id_netsent, operator_id_paged, retries_attempted, server)
VALUES (@id, 0, '(Job outcome)', 0, @d, 10000, 5, 'The job failed. Step 1 (rebuild) error 1205: deadlock victim.', 0, 0, 0, 0, 0, 0, @@SERVERNAME);
GO
