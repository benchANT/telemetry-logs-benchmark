-- technically same schema as schema_01.sql, but with a different name to avoid confusion

create database simple_schema_ordered_cluster_day_source_hour_level;

create or replace table simple_schema_ordered_cluster_day_source_hour_level.public.logs_c
     (
      timestamp timestamp,
      source varchar,
      node varchar,
      level varchar,
      component varchar,
      clientrequestid varchar,
      message varchar,
      properties varchar
     )
     CLUSTER BY (DATE_TRUNC('day', timestamp), source, DATE_TRUNC('hour', timestamp), level);