SET NOCOUNT ON;
-- Run in each user database. Indexes over 30% fragmented with more than 1000 pages.
SELECT 'SQL-FRAGMENTED|' + DB_NAME() + '.' + OBJECT_NAME(ps.object_id) + '.' + i.name + '|' + CONVERT(varchar(10), CAST(ps.avg_fragmentation_in_percent AS int)) + '% fragmented, ' + CONVERT(varchar(12), ps.page_count) + ' pages.'
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED') ps
JOIN sys.indexes i ON i.object_id = ps.object_id AND i.index_id = ps.index_id
WHERE ps.avg_fragmentation_in_percent > 30 AND ps.page_count > 1000 AND i.name IS NOT NULL;
