-- same table definition as schema_03.sql (clustering key: day), but loaded from the stage
-- in the order of the input files, like schema_01.sql / ingest_01.sql (see ingest_22.sql)

create database simple_schema_cluster_day;

create or replace table simple_schema_cluster_day.public.logs_c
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
     CLUSTER BY (DATE_TRUNC('day', timestamp));