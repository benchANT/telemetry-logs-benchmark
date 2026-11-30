-- technically same schema as schema_08.sql,
-- but with Properties as a VARIANT instead of a VARCHAR, to allow for more efficient queries on the JSON data

create database variant_schema_ordered_cluster_day_level_source_hour;

create or replace table variant_schema_ordered_cluster_day_level_source_hour.public.logs_c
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