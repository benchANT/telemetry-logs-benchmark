-- As schema_03 (cluster_level_source): partitioned by day, with the cluster key Timestamp, Level, Source.
-- Timestamp is clustered as the raw column: BigQuery's CLUSTER BY takes column names only, no expressions.

CREATE SCHEMA IF NOT EXISTS cluster_timestamp_level_source OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE cluster_timestamp_level_source.logs (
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
CLUSTER BY Timestamp, Level, Source;
