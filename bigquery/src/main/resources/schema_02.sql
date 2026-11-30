-- As schema_00 (basic), but partitioned by hour instead of by day, no clustering. GigaOm's table (setup0/schema.sql)
-- combines hourly partitions with the cluster key ClientRequestId, Source, Level, Component.

CREATE SCHEMA IF NOT EXISTS basic_partition_hour OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE basic_partition_hour.logs (
  Timestamp TIMESTAMP,
  Source STRING,
  Node STRING,
  Level STRING,
  Component STRING,
  ClientRequestId STRING,
  Message STRING,
  Properties STRING
)
PARTITION BY TIMESTAMP_TRUNC(Timestamp, HOUR);
