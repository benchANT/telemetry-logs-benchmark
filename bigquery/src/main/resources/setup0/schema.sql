-- GigaOm's table design (bootstrap.sql in this folder) in the dataset gigaom: partitioned by hour on Timestamp,
-- CLUSTER BY ClientRequestId, Source, Level, Component; Properties as STRING; dataset options as basic (schema_00.sql).

CREATE SCHEMA IF NOT EXISTS gigaom OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE gigaom.logs (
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
CLUSTER BY ClientRequestId, Source, Level, Component;
