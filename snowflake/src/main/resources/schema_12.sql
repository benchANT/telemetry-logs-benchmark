-- same schema and cluster key as schema_11.sql (setupC: VARIANT Properties with integer durations),
-- in a second database; ingest_12.sql fills it from the setupC table in time order, without a conversion

create database variant_schema_time_opt_ordered_cluster_day_level_source_hour_2;

create or replace table variant_schema_time_opt_ordered_cluster_day_level_source_hour_2.public.logs_c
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
