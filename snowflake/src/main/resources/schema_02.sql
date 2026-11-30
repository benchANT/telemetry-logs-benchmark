-- technically same schema as schema_01.sql, but with a different name to avoid confusion

create database simple_schema_ordered;

create or replace table simple_schema_ordered.public.logs_c
     (
      timestamp timestamp,
      source varchar,
      node varchar,
      level varchar,
      component varchar,
      clientrequestid varchar,
      message varchar,
      properties varchar
     );
