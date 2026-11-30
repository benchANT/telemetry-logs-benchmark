-- As schema_11 (partitioned by day, cluster key Level, Source, Timestamp, search index on ClientRequestId with
-- NO_OP_ANALYZER), but with Properties as JSON instead of STRING, so that the two tables differ only in the type of
-- Properties. Filled from the table of schema_11.sql by INSERT ... SELECT (ingest_15.sql), which converts Properties
-- to JSON (a load with `Properties JSON` fails on the lists in single quotes, see there).
-- JSON type (documentation, "Working with JSON data"): field access returns JSON, conversion functions (INT64, STRING,
-- LAX_*, JSON_VALUE) give SQL values; JSON columns can't be used for clustering, GROUP BY, ORDER BY or comparisons.
-- Storage (Google Cloud blog "How BigQuery powers semi-structured data storage"): "On ingestion, JSON data is shredded
-- into virtual columns"; "only the virtual columns matching the requested JSON paths are scanned".

CREATE SCHEMA IF NOT EXISTS cluster_level_source_timestamp_idx_clientrequestid_noop_json OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs (
  Timestamp TIMESTAMP,
  Source STRING,
  Node STRING,
  Level STRING,
  Component STRING,
  ClientRequestId STRING,
  Message STRING,
  Properties JSON
)
PARTITION BY TIMESTAMP_TRUNC(Timestamp, DAY)
CLUSTER BY Level, Source, Timestamp;

-- Search index: the same as in schema_11.sql. Run this statement only after the fill of ingest_15.sql.
-- The index is built in the background; measure only once its coverage_percentage in INFORMATION_SCHEMA.SEARCH_INDEXES is 100.

CREATE SEARCH INDEX logs_idx_clientrequestid_noop
ON cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs (
  ClientRequestId OPTIONS (index_granularity = 'COLUMN'))
OPTIONS (analyzer = 'NO_OP_ANALYZER');
