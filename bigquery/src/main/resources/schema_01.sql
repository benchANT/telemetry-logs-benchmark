-- As schema_00 (basic): partitioned by day, no clustering; the rows are inserted in time order (ingest_01.sql).

CREATE SCHEMA IF NOT EXISTS basic_insert_by_time OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE basic_insert_by_time.logs (
  Timestamp TIMESTAMP,
  Source STRING,
  Node STRING,
  Level STRING,
  Component STRING,
  ClientRequestId STRING,
  Message STRING,
  Properties STRING
)
PARTITION BY TIMESTAMP_TRUNC(Timestamp, DAY);
