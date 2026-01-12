CANCEL JOBS (
  SELECT job_id
  FROM [SHOW CHANGEFEED JOBS]
  WHERE status = 'running'
);