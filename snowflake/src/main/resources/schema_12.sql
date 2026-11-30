-- same as schema_10.sql (VARIANT Properties, same cluster key)
-- but with a different database name for the time-optimized ingestion (ingest_11.sql)
-- ingest_11.sql converts duration/cpuTime/downloadDuration from time strings
-- ("[D.]HH:MM:SS.fffffff") to integer microseconds, replacing the original values

create database variant_schema_time_opt_ordered_cluster_day_level_source_hour_retry;

create or replace table variant_schema_time_opt_ordered_cluster_day_level_source_hour_retry.public.logs_c
     (
      timestamp timestamp,
      source varchar,
      node varchar,
      level varchar,
      component varchar,
      clientrequestid varchar,
      message varchar,
      properties variant
     )
     CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp));
