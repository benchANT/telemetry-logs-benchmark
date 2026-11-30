-- zero-copy clone of the rebuilt setupC table (schema_12.sql / ingest_12.sql: copy of the setupC table,
-- VARIANT Properties with duration/cpuTime/downloadDuration in microseconds,
-- CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp)))
-- shares the original's micro-partitions, so the layout is the same; no search optimization
-- reference for the search optimization test in schema_18.sql

create database variant_schema_time_opt_ordered_cluster_day_level_source_hour_retry_clone
  clone variant_schema_time_opt_ordered_cluster_day_level_source_hour_retry;
