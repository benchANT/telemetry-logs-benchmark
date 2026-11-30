-- As schema_10 (partitioned by day, cluster key Level, Source, Timestamp), with a search index on ClientRequestId
-- only, with NO_OP_ANALYZER (no tokenizer; end of this file, created after the load).

CREATE SCHEMA IF NOT EXISTS cluster_level_source_timestamp_idx_clientrequestid_noop OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE cluster_level_source_timestamp_idx_clientrequestid_noop.logs (
  Timestamp TIMESTAMP,
  Source STRING,
  Node STRING,
  Level STRING,
  Component STRING,
  ClientRequestId STRING,
  Message STRING,
  Properties STRING
)
PARTITION BY TIMESTAMP_TRUNC(Timestamp, DAY)
CLUSTER BY Level, Source, Timestamp;

-- Search index. Run this statement only after the load of ingest_11.sql, as for schema_10.sql. NO_OP_ANALYZER
-- "extracts the input text as a single term (token). No formatting is applied to the resulting term" (text analysis
-- reference), so each value is one case-sensitive term, as Q05's `ClientRequestId in (...)` compares it. Against
-- schema_10's index, only the column set (no Message) and the analyzer differ; index_granularity = 'COLUMN' as there.
-- The index is built in the background; measure only once its coverage_percentage in INFORMATION_SCHEMA.SEARCH_INDEXES is 100.

CREATE SEARCH INDEX logs_idx_clientrequestid_noop
ON cluster_level_source_timestamp_idx_clientrequestid_noop.logs (
  ClientRequestId OPTIONS (index_granularity = 'COLUMN'))
OPTIONS (analyzer = 'NO_OP_ANALYZER');
