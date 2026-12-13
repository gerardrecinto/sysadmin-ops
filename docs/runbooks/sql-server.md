# SQL Server runbook

Run `scripts/run-sql-checks.sh` (container) or run each `sql/*.sql` with sqlcmd on the instance. No full backup: back up now, then create the job. Orphaned user: `ALTER USER name WITH LOGIN = name`. Fragmentation: REORGANIZE under 30%, REBUILD above, in the window. Percent growth: `ALTER DATABASE ... MODIFY FILE (NAME=..., FILEGROWTH=256MB)`.
