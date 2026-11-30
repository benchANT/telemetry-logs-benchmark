-- The basic.logs layout (schema_00.sql: partitioned by day, no cluster key) with
--   (a) a search index on all text columns (end of this file; created after the load), and
--   (b) Properties as JSON, durations inside it as integers (whole microseconds).
-- Loaded directly from the data files by ingest_17.sql (external tables + INSERT ... SELECT with the conversion of
-- Properties): LOAD DATA can't transform values, and the Python-style lists in Properties are not JSON.
-- JSON type (documentation, "Work with JSON data in GoogleSQL"): no partitioning, clustering, GROUP BY, ORDER BY or
-- comparisons on JSON values; no declared structure: on ingestion, JSON is shredded into virtual columns automatically.

CREATE SCHEMA IF NOT EXISTS production_json_idx OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE production_json_idx.logs (
  Timestamp TIMESTAMP,
  Source STRING,
  Node STRING,
  Level STRING,
  Component STRING,
  ClientRequestId STRING,
  Message STRING,
  Properties JSON
)
PARTITION BY TIMESTAMP_TRUNC(Timestamp, DAY);

-- Search index on all text columns. Run this statement only some time after the last INSERT of ingest_17.sql:
-- an index created minutes after a fill can stay below full coverage until it is recreated.
--   - ALL COLUMNS: "If data types are not specified, creates a search index on every column in the table which
--     contains a STRING field" (DDL reference): Source, Node, Level, Component, ClientRequestId, Message and the string
--     values inside Properties. Not indexed: Timestamp (the search page lists only = and IN as eligible predicates for
--     indexed timestamps; the benchmark's time windows are ranges) and the numbers inside Properties.
--   - LOG_ANALYZER (the default, named explicitly): splits at non-letter delimiters, lower-cases ASCII; serves SEARCH,
--     =, IN, LIKE 'prefix%', STARTS_WITH, ENDS_WITH and LOWER/UPPER(col) = literal.
--   - default_index_column_granularity = 'COLUMN' (the default is 'GLOBAL'): a token leads only to the files in which
--     it occurs in the searched column. Up to 63 such columns per table (quotas page); here seven.
-- "You can create only one search index per base table."
-- The index is built in the background; measure only once its coverage_percentage in INFORMATION_SCHEMA.SEARCH_INDEXES
-- is 100 and last_refresh_time is after the last INSERT.

CREATE SEARCH INDEX logs_idx_all
ON production_json_idx.logs (ALL COLUMNS)
OPTIONS (analyzer = 'LOG_ANALYZER', default_index_column_granularity = 'COLUMN');
