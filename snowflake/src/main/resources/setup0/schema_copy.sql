-- zero-copy clone of the GigaOm table (schema.sql in this folder): shares the original's micro-partitions,
-- so the layout is the same; no search optimization
-- reference for the search optimization test in schema_copy_sos.sql

create database gigaom_copy
  clone gigaom;
