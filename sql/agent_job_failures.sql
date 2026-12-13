SET NOCOUNT ON;
-- SQL Agent jobs whose last outcome in the past 24 hours was a failure.
SELECT 'SQL-JOB-FAILED|' + j.name + '|Failed at ' + CONVERT(varchar(16), msdb.dbo.agent_datetime(h.run_date, h.run_time), 120) + ': ' + LEFT(h.message, 120)
FROM msdb.dbo.sysjobs j
JOIN msdb.dbo.sysjobhistory h ON h.job_id = j.job_id AND h.step_id = 0
WHERE h.run_status = 0
  AND msdb.dbo.agent_datetime(h.run_date, h.run_time) > DATEADD(hour, -24, GETDATE());
