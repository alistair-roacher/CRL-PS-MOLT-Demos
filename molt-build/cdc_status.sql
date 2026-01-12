    select job_id, readable_high_water_timestamptz, running_status
    from [SHOW CHANGEFEED JOBS]
    where status='running'; 