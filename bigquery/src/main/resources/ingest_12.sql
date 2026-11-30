-- Loads the data set into cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs
-- (schema_12.sql), one LOAD DATA per day (2014-03-08 .. 2014-03-16), with the same statements as ingest_00.sql.
-- The search index is defined in schema_12.sql and is created after this load.
-- BigQuery sorts the rows of each load by the cluster key ("A clustered table maintains the sort properties in the
-- context of each operation that modifies it", clustered tables documentation).

LOAD DATA INTO cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/08/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/09/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/10/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/11/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/12/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/13/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/14/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/15/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

LOAD DATA INTO cluster_level_source_component_timestamp_idx_clientrequestid_noop.logs (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
FROM FILES (
  format = 'CSV', uris = ['<data-url>/2014/03/16/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);
