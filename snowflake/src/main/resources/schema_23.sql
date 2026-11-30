-- query-unaware table: the columns of schema_01.sql (no clustering key), but with Properties as VARIANT,
-- parsed at load; the durations stay text (COPY transformations support no arithmetic to convert them)
-- loaded from the stage in file order with ingest_23.sql
-- no search optimization; the setups with search optimization are zero-copy clones of this table
-- (schema_24.sql, schema_25.sql)
-- run as SYSADMIN, the role of the benchmark client

use role sysadmin;

create database production_variant;

create or replace table production_variant.public.logs_c
     (
      timestamp timestamp,
      source varchar,
      node varchar,
      level varchar,
      component varchar,
      clientrequestid varchar,
      message varchar,
      properties variant
     );
