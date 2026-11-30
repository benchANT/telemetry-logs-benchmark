-- As schema_05 (cluster key Level, Source, Timestamp), but partitioned by hour instead of by day, as schema_08.

CREATE SCHEMA IF NOT EXISTS cluster_level_source_timestamp_partition_hour OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE cluster_level_source_timestamp_partition_hour.logs (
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
CLUSTER BY Level, Source, Timestamp;
