SET NOCOUNT ON;
-- Run in each user database. SQL users whose login no longer exists.
SELECT 'SQL-ORPHAN-USER|' + DB_NAME() + '.' + dp.name + '|Database user has no matching server login.'
FROM sys.database_principals dp
LEFT JOIN sys.server_principals sp ON dp.sid = sp.sid
WHERE dp.type IN ('S', 'U') AND dp.authentication_type_desc = 'INSTANCE'
  AND dp.principal_id > 4 AND sp.sid IS NULL;
