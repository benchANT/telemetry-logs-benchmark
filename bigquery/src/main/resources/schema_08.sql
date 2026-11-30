-- As schema_03 (cluster key Level, Source), but partitioned by hour instead of by day, as schema_02.

CREATE SCHEMA IF NOT EXISTS cluster_level_source_partition_hour OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE cluster_level_source_partition_hour.logs (
  Timestamp TIMESTAMP,
  Source STRING,
  Node STRING,
  Level STRING,
  Component STRING,
  ClientRequestId STRING,
  Message STRING,
  Properties STRING
)
PARTITION BY TIMESTAMP_TRUNC(Timestamp, HOUR)
CLUSTER BY Level, Source;
