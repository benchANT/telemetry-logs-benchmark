-- As schema_05 (partitioned by day, cluster key Level, Source, Timestamp), with a search index on Message and
-- ClientRequestId (LOG_ANALYZER, index_granularity = 'COLUMN' on both columns; end of this file, created after the
-- load).

CREATE SCHEMA IF NOT EXISTS cluster_level_source_timestamp_idx_message_clientrequestid OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE cluster_level_source_timestamp_idx_message_clientrequestid.logs (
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

-- Search index. Run this statement only after the load of ingest_10.sql: indexing newly ingested data takes about
-- three times the resources of indexing an existing table (documentation). "You can create only one search index
-- per base table"; the analyzer is an option of the index (DDL reference). LOG_ANALYZER with its default
-- delimiters (named explicitly; it is the default).
-- The index is built in the background; measure only once its coverage_percentage in INFORMATION_SCHEMA.SEARCH_INDEXES is 100.

CREATE SEARCH INDEX logs_idx_message_clientrequestid
ON cluster_level_source_timestamp_idx_message_clientrequestid.logs (
  Message OPTIONS (index_granularity = 'COLUMN'),
  ClientRequestId OPTIONS (index_granularity = 'COLUMN'))
OPTIONS (analyzer = 'LOG_ANALYZER');
