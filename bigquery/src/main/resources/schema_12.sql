-- As schema_11, but with Component in the cluster key, in front of Timestamp: Level, Source, Component, Timestamp
-- (BigQuery allows up to four clustering columns). Partitioned by day; search index on ClientRequestId with
-- NO_OP_ANALYZER (end of this file, created after the load), as schema_11, so that the two tables differ only in the
-- cluster key. Q14 filters on Component = 'DOWNLOADER'.

CREATE SCHEMA IF NOT EXISTS cluster_level_source_component_timestamp_idx_clientrequestid_noop OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs (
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
CLUSTER BY Level, Source, Component, Timestamp;

-- Search index: the same as in schema_11.sql. Run this statement only after the load of ingest_12.sql.
-- The index is built in the background; measure only once its coverage_percentage in INFORMATION_SCHEMA.SEARCH_INDEXES is 100.

CREATE SEARCH INDEX logs_idx_clientrequestid_noop
ON cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs (
  ClientRequestId OPTIONS (index_granularity = 'COLUMN'))
OPTIONS (analyzer = 'NO_OP_ANALYZER');
