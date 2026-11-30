-- Loads the data set into gigaom.logs (schema.sql) like basic.logs (ingest_00.sql), one LOAD DATA per day.
-- GigaOm loaded their CSV files with bq load as well, but allowed up to 10,000 bad records (--max_bad_records 10000);
-- here none.

LOAD DATA INTO gigaom.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/08/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO gigaom.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/09/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO gigaom.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/10/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO gigaom.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/11/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO gigaom.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/12/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO gigaom.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/13/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO gigaom.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/14/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO gigaom.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/15/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO gigaom.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/16/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);
