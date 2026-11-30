-- Loads the data set into basic_partition_hour.logs (schema_02.sql, hourly partitions), one LOAD DATA per day
-- (2014-03-08 .. 2014-03-16), with the same statements as ingest_00.sql (basic.logs).

LOAD DATA INTO basic_partition_hour.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/08/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic_partition_hour.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/09/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic_partition_hour.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/10/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic_partition_hour.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/11/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic_partition_hour.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/12/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic_partition_hour.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/13/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic_partition_hour.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/14/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic_partition_hour.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/15/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic_partition_hour.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/16/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);
