-- zero-copy clone of the vanilla table (schema_01.sql: VARCHAR Properties, no clustering key,
-- rows in the order of the input files, loaded by ingest_01.sql)
-- shares the original's micro-partitions, so the layout is the same; no search optimization
-- reference for the search optimization test in schema_20.sql

create database simple_schema_clone
  clone simple_schema;