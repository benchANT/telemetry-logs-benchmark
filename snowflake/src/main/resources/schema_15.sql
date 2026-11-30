-- zero-copy clone of the setupB table (schema_10.sql: VARIANT Properties,
-- CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp)))
-- shares the original's micro-partitions, so the layout is the same; no search optimization
-- reference for the search optimization test in schema_16.sql

create database variant_schema_ordered_cluster_day_level_source_hour_clone
  clone variant_schema_ordered_cluster_day_level_source_hour;
