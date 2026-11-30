-- As schema_15 (Properties as JSON), but the durations inside Properties are stored as integers (whole microseconds)
-- instead of the duration text [d.]hh:mm:ss[.fffffff]: a type change of existing fields at ingestion, no additional
-- column. Keys: duration (Q13), downloadDuration (Q14), cpuTime (Q15), the only duration keys. Filled from the table of
-- schema_15.sql by INSERT ... SELECT with the conversion (ingest_16.sql): BigQuery's LOAD DATA can't transform values.
-- The same search index as schema_11.sql and schema_15.sql (end of this file; created after the fill), so that the
-- tables of schema_15.sql and schema_16.sql differ only in the duration values.

CREATE SCHEMA IF NOT EXISTS cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs (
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

-- Search index: the same as in schema_11.sql. Run this statement only after the fill of ingest_16.sql.
-- The index is built in the background; measure only once its coverage_percentage in INFORMATION_SCHEMA.SEARCH_INDEXES is 100.

CREATE SEARCH INDEX logs_idx_clientrequestid_noop
ON cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs (
  ClientRequestId OPTIONS (index_granularity = 'COLUMN'))
OPTIONS (analyzer = 'NO_OP_ANALYZER');
