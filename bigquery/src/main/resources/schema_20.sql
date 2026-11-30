-- The HOUR-partitioned table of schema_19.sql without a search index, as a table clone in a dataset of its own, for
-- measurements without an index and with BI Engine. The clone has the same columns, partitioning and rows, and no
-- search index.
--
-- Clone ("Introduction to table clones"):
--   - "You can clone a table between datasets in the same project", "the destination dataset for the table clone must
--     be in the same region"; "When a table clone is created, there is initially no storage cost for the table clone";
--     "Table clone creation is subject to BigQuery limits on copy jobs".
--   - "If you clone a table that has data in time travel, the data in time travel is not included in the table clone."
--   - "If data is changed or deleted in the base table that also exists in a table clone, then you are charged for the
--     table clone storage of the changed or deleted data".
--   - A clone doesn't take over the base table's search index (observed), so the clone can be created before or after
--     the index of schema_19.sql.
--
-- Keep this table without a search index. With a search index on the table, BI Engine was blocked for every query with
-- a filter the index could evaluate (=, IN, STARTS_WITH, SEARCH), even on columns the index didn't cover. BI Engine
-- documentation ("BI Engine overview", Limitations): not supported are queries "that use search and vector search
-- functions" or that "are optimized by search indexes or vector indexes".
--
-- BI Engine and this table (same page; the client logs bi_engine_mode, bi_engine_acceleration_mode and
-- bi_engine_reasons per job):
--   - JSON: "Querying JSON data (error message: JSON native type is not supported.)"; for preferred tables: "JSON type
--     columns aren't supported and aren't accelerated by BI Engine". Properties is JSON here. Whether queries that don't
--     read Properties are accelerated isn't documented.
--   - Window functions are accelerated only if "The table isn't partitioned" (the window stages of Q13, Q15, Q17, Q18).
--   - The capacity is billed per GiB-hour while it exists, independently of the slot reservation.

CREATE SCHEMA IF NOT EXISTS production_json_hour OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE production_json_hour.logs
CLONE production_json_dataidx_hour.logs;
