SET NOCOUNT ON;
-- Data and log files that grow by percent instead of a fixed size.
SELECT 'SQL-PCT-GROWTH|' + DB_NAME(database_id) + '.' + name + '|Grows by ' + CONVERT(varchar(5), growth) + ' percent.'
FROM sys.master_files
WHERE is_percent_growth = 1 AND database_id > 4;
