-- The search index of schema_17.sql (one search index on ALL COLUMNS) on an HOUR-partitioned table: the hourly
-- counterpart of production_json_idx (schema_17.sql) and of production_json_dataidx_hour (schema_19.sql), which has the
-- data-based index.
--
-- Order:
--   1) this file, part 1: the dataset;
--   2) ingest_21.sql: the table, as a clone of production_json_hour.logs;
--   3) this file, part 2: the search index.
--
-- The table: a clone of production_json_hour.logs (schema_20.sql), itself a clone of production_json_dataidx_hour.logs
-- (schema_19.sql, loaded by ingest_19.sql): HOUR partitions, Properties as JSON with integer durations, the URL lists as
-- {"array": [...]}. "The table that is being cloned must be a table, a table clone, or a table snapshot" (DDL
-- reference), so a clone of a clone is allowed. A clone doesn't take over a search index, and production_json_hour has
-- none.
--
-- The index: the statement of schema_17.sql with the dataset name replaced.
--   - ALL COLUMNS: "If data types are not specified, creates a search index on every column in the table which contains
--     a STRING field" (DDL reference): Source, Node, Level, Component, ClientRequestId, Message and the string values in
--     Properties; not Timestamp, not the numbers inside Properties.
--   - LOG_ANALYZER (the default, named explicitly); default_index_column_granularity = 'COLUMN' (a token leads only to
--     the files in which it occurs in the searched column).
--   - Built in the background; measure only once coverage_percentage is 100.

CREATE SCHEMA IF NOT EXISTS production_json_idx_hour OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

-- =====================================================================================================================
-- Part 2: the search index (after ingest_21.sql)
-- =====================================================================================================================

CREATE SEARCH INDEX logs_idx_all
ON production_json_idx_hour.logs (ALL COLUMNS)
OPTIONS (analyzer = 'LOG_ANALYZER', default_index_column_granularity = 'COLUMN');
