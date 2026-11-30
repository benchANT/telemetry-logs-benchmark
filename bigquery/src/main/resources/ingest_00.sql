-- Loads the data set into the base table basic.logs (schema_00.sql), one LOAD DATA per day (2014-03-08 .. 2014-03-16).
-- <data-url>: location of the data files (gzip-compressed CSV without a header row, one folder per day; messages may
-- contain quoted line breaks). Empty fields are loaded with BigQuery's default (NULL).

LOAD DATA INTO basic.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/08/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/09/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/10/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/11/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/12/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/13/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/14/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/15/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO basic.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/16/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);
