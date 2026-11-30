-- The table of schema_21.sql (dataset production_json_idx_hour): a clone of production_json_hour.logs (schema_20.sql).
-- Run after part 1 of schema_21.sql; then part 2 there (the index).
--
-- Clone ("Introduction to table clones"): "You can clone a table between datasets in the same project"; "When a table
-- clone is created, there is initially no storage cost for the table clone"; "Table clone creation is subject to
-- BigQuery limits on copy jobs". Data in time travel isn't included. The rows were loaded from the data files by
-- ingest_19.sql (one INSERT ... SELECT per day, in file order); a clone presumably shares the base table's storage
-- blocks, so queries on this table see the same layout as on the tables of schema_19.sql and schema_20.sql.

CREATE TABLE production_json_idx_hour.logs
CLONE production_json_hour.logs;
