-- zero-copy clone of the GigaOm table (schema.sql in this folder), as in schema_copy.sql, plus search optimization
-- as in GigaOm's setup (setup.Github/bootstrap.sql): for the whole table, without an ON clause
-- (GigaOm also runs "grant add search optimization on schema public to role sysadmin;", only needed
-- if SYSADMIN doesn't own the schema)
-- the search access path is built in the background; measure only after SHOW TABLES reports
-- search_optimization_progress = 100

create database gigaom_copy_sos
  clone gigaom;

alter table gigaom_copy_sos.public.logs_c
  add search optimization;
