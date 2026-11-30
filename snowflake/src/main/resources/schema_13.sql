-- zero-copy clone of the setupA table (schema_08.sql: VARCHAR Properties,
-- CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp)))
-- shares the original's micro-partitions, so the layout is the same; no search optimization
-- reference for the search optimization test in schema_14.sql

create database simple_schema_ordered_cluster_day_level_source_hour_clone
  clone simple_schema_ordered_cluster_day_level_source_hour;