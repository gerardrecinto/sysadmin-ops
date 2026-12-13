#!/usr/bin/env bash
# Run every sql/*.sql check against a SQL Server container and print RULE|target|detail lines.
# Usage: scripts/run-sql-checks.sh [container] ; env SA_PASSWORD (default for the sample container)
set -euo pipefail
C="${1:-mssql}"
PW="${SA_PASSWORD:-Sample_Passw0rd!}"
here="$(cd "$(dirname "$0")/.." && pwd)"
q() { docker exec -i "$C" /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$PW" -h -1 -W "$@" | tr -d '\r' | grep -E '^SQL-' || true; }
for f in backup_coverage agent_job_failures; do q -i /dev/stdin < "$here/sql/$f.sql"; done
dbs="$(docker exec -i "$C" /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$PW" -h -1 -W -Q "SET NOCOUNT ON; SELECT name FROM sys.databases WHERE database_id > 4 AND state_desc='ONLINE'" | tr -d '\r' | grep -v '^$')"
for db in $dbs; do
  for f in orphaned_users fragmentation; do q -d "$db" -i /dev/stdin < "$here/sql/$f.sql"; done
done
q -i /dev/stdin < "$here/sql/file_growth.sql"
