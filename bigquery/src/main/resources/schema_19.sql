-- As schema_18.sql (Properties as JSON with integer durations; the search index logs_idx_data on Source, Level,
-- ClientRequestId, Message, Properties with LOG_ANALYZER and COLUMN granularity, reasons from the data there), with
-- HOUR instead of DAY partitions. The statements are identical to schema_18.sql apart from the dataset name and
-- PARTITION BY TIMESTAMP_TRUNC(Timestamp, HOUR). Order: this file up to the table, ingest_19.sql (load directly from
-- the data files, in file order), then the search index at the end of this file.
--
-- Why HOUR partitions, from the data ("Introduction to partitioned tables"):
--   - "Choose hourly partitioning if your tables have a high volume of data that spans a short date range",
--     "typically less than six months of timestamp values". Our data: 4,091,441,279 rows, 958 GiB logical, 8.5 days
--     (2014-03-08 00:00 to 2014-03-16 12:40 UTC). "Daily partitioning is the default partitioning type."
--   - Against it: "Consider clustering a table instead of partitioning a table" when "Partitioning results in a small
--     amount of data per partition (approximately less than 10 GB)". Hourly partitions hold about 4.5 GiB logical
--     each. This table has no cluster key, as schema_18.sql.
--   - The data files are clustered by source and hour: one source and one clock hour per file, so each file's rows
--     fall into a single hourly partition.
--   - 205 partitions: 8 full days of 24 hours plus 13 hours of 2014-03-16 (as basic_partition_hour). Limits (quotas
--     page): 10,000 partitions per table, 4,000 partitions per job; each INSERT of ingest_19.sql writes the 24
--     partitions of one day.
--   - GigaOm's BigQuery table used HOUR partitions as well (setup0/schema.sql).

CREATE SCHEMA IF NOT EXISTS production_json_dataidx_hour OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE production_json_dataidx_hour.logs (
  Timestamp TIMESTAMP,
  Source STRING,
  Node STRING,
  Level STRING,
  Component STRING,
  ClientRequestId STRING,
  Message STRING,
  Properties JSON
)
PARTITION BY TIMESTAMP_TRUNC(Timestamp, HOUR);

-- Search index: the statement of schema_18.sql (reasons there). Run it only some time after the last INSERT of
-- ingest_19.sql. The index is built in the background; measure only once its coverage_percentage in INFORMATION_SCHEMA.SEARCH_INDEXES is 100.

CREATE SEARCH INDEX logs_idx_data
ON production_json_dataidx_hour.logs (Source, Level, ClientRequestId, Message, Properties)
OPTIONS (analyzer = 'LOG_ANALYZER', default_index_column_granularity = 'COLUMN');
