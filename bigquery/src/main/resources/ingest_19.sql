-- Loads the data set into production_json_dataidx_hour.logs (schema_19.sql, HOUR partitions), one INSERT ... SELECT per day
-- (2014-03-08 .. 2014-03-16), directly from the data files: the same files, the same CSV options, the same column list
-- as basic.logs (ingest_00.sql), no sorting. Only Properties is converted:
--   - an empty field (SQL NULL, as in basic.logs) stays SQL NULL;
--   - a JSON object keeps all its keys and values, except the three durations (duration, cpuTime, downloadDuration),
--     whose text [d.]hh:mm:ss[.fffffff] becomes an integer: whole microseconds, the 7th fractional digit truncated
--     (the general parser of ingest_16.sql and setupA.tweaked.2, same text). A duration that doesn't parse stays
--     unchanged;
--   - a list of blob URLs in single quotes (a text starting with '[') becomes {"array": <text with ' replaced by ">},
--     a JSON object holding an array of strings (as in ingest_15.sql). A text for which the result is not valid JSON
--     makes the INSERT fail (PARSE_JSON without SAFE): no value is changed or dropped silently.
-- Why not LOAD DATA as for basic.logs: LOAD DATA can't transform values, and the lists are not JSON. Hence external
-- tables over the files of each day (permanent: "The CREATE EXTERNAL TABLE statement does not support creating
-- temporary external tables", DDL reference) and INSERT ... SELECT with the conversion. The external tables, the
-- conversion functions and their dataset are dropped at the end (part 3).
-- The search index of schema_19.sql is created some time after the last INSERT.
-- Each INSERT writes the 24 hourly partitions of its day (limit: 4,000 partitions per job).

-- =====================================================================================================================
-- Part 1: dataset, conversion functions, external tables (metadata only)
-- =====================================================================================================================

CREATE SCHEMA IF NOT EXISTS production_json_dataidx_hour_files OPTIONS (
  location = 'europe-west3'
);

-- The general duration parser (text identical to DurationUs in ingest_16.sql): anchored [d.]hh:mm:ss[.f...], any day
-- count, fraction truncated to microseconds, NULL for anything else.
CREATE OR REPLACE FUNCTION production_json_dataidx_hour_files.duration_us(v STRING) RETURNS INT64 AS (
  if(not regexp_contains(v, r'^(?:\d+\.)?\d+:\d+:\d+(?:\.\d+)?$'), null,
    (((ifnull(cast(regexp_extract(v, r'^(\d+)\.\d+:\d+:\d+(?:\.\d+)?$') as int64), 0) * 24
        + cast(regexp_extract(v, r'^(?:\d+\.)?(\d+):\d+:\d+(?:\.\d+)?$') as int64)) * 60
        + cast(regexp_extract(v, r'^(?:\d+\.)?\d+:(\d+):\d+(?:\.\d+)?$') as int64)) * 60
        + cast(regexp_extract(v, r'^(?:\d+\.)?\d+:\d+:(\d+)(?:\.\d+)?$') as int64)) * 1000000
    + cast(substr(concat(ifnull(regexp_extract(v, r'^(?:\d+\.)?\d+:\d+:\d+\.(\d+)$'), ''), '000000'), 1, 6) as int64))
);

-- One duration value: the integer if the text parses, otherwise the value unchanged (a JSON string that doesn't parse,
-- a JSON null; SQL NULL for a missing key, which JSON_SET then ignores, create_if_missing => false).
CREATE OR REPLACE FUNCTION production_json_dataidx_hour_files.duration_json(d JSON) RETURNS JSON AS (
  if(production_json_dataidx_hour_files.duration_us(json_value(d)) is null, d,
     to_json(production_json_dataidx_hour_files.duration_us(json_value(d))))
);

-- A JSON object with its three duration keys converted; "If FALSE, only existing JSONPath values are replaced"
-- (JSON_SET), so objects without these keys stay unchanged.
CREATE OR REPLACE FUNCTION production_json_dataidx_hour_files.properties_object(p JSON) RETURNS JSON AS (
  json_set(p,
    '$.duration', production_json_dataidx_hour_files.duration_json(json_query(p, '$.duration')),
    '$.downloadDuration', production_json_dataidx_hour_files.duration_json(json_query(p, '$.downloadDuration')),
    '$.cpuTime', production_json_dataidx_hour_files.duration_json(json_query(p, '$.cpuTime')),
    create_if_missing => false)
);

-- The loaded text of Properties -> JSON.
CREATE OR REPLACE FUNCTION production_json_dataidx_hour_files.properties_json(h STRING) RETURNS JSON AS (
  case
    when h is null then null
    when starts_with(h, '[') then parse_json(concat('{"array":', replace(h, "'", '"'), '}'))
    else production_json_dataidx_hour_files.properties_object(parse_json(h))
  end
);

-- External tables, one per day: the files and CSV options of ingest_00.sql (54,288 gzip-compressed CSV files without a
-- header row, messages with quoted line breaks), Properties read as text.

CREATE EXTERNAL TABLE production_json_dataidx_hour_files.day_20140308 (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
OPTIONS (
  format = 'CSV', uris = ['<data-url>/2014/03/08/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

CREATE EXTERNAL TABLE production_json_dataidx_hour_files.day_20140309 (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
OPTIONS (
  format = 'CSV', uris = ['<data-url>/2014/03/09/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

CREATE EXTERNAL TABLE production_json_dataidx_hour_files.day_20140310 (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
OPTIONS (
  format = 'CSV', uris = ['<data-url>/2014/03/10/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

CREATE EXTERNAL TABLE production_json_dataidx_hour_files.day_20140311 (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
OPTIONS (
  format = 'CSV', uris = ['<data-url>/2014/03/11/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

CREATE EXTERNAL TABLE production_json_dataidx_hour_files.day_20140312 (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
OPTIONS (
  format = 'CSV', uris = ['<data-url>/2014/03/12/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

CREATE EXTERNAL TABLE production_json_dataidx_hour_files.day_20140313 (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
OPTIONS (
  format = 'CSV', uris = ['<data-url>/2014/03/13/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

CREATE EXTERNAL TABLE production_json_dataidx_hour_files.day_20140314 (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
OPTIONS (
  format = 'CSV', uris = ['<data-url>/2014/03/14/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

CREATE EXTERNAL TABLE production_json_dataidx_hour_files.day_20140315 (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
OPTIONS (
  format = 'CSV', uris = ['<data-url>/2014/03/15/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

CREATE EXTERNAL TABLE production_json_dataidx_hour_files.day_20140316 (
  Timestamp TIMESTAMP, Source STRING, Node STRING, Level STRING, Component STRING,
  ClientRequestId STRING, Message STRING, Properties STRING)
OPTIONS (
  format = 'CSV', uris = ['<data-url>/2014/03/16/*'], compression = 'GZIP',
  allow_quoted_newlines = TRUE, max_bad_records = 0, skip_leading_rows = 0);

-- =====================================================================================================================
-- Part 2: the nine INSERTs, one per day
-- =====================================================================================================================

INSERT INTO production_json_dataidx_hour.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
       production_json_dataidx_hour_files.properties_json(Properties)
FROM production_json_dataidx_hour_files.day_20140308;

INSERT INTO production_json_dataidx_hour.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
       production_json_dataidx_hour_files.properties_json(Properties)
FROM production_json_dataidx_hour_files.day_20140309;

INSERT INTO production_json_dataidx_hour.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
       production_json_dataidx_hour_files.properties_json(Properties)
FROM production_json_dataidx_hour_files.day_20140310;

INSERT INTO production_json_dataidx_hour.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
       production_json_dataidx_hour_files.properties_json(Properties)
FROM production_json_dataidx_hour_files.day_20140311;

INSERT INTO production_json_dataidx_hour.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
       production_json_dataidx_hour_files.properties_json(Properties)
FROM production_json_dataidx_hour_files.day_20140312;

INSERT INTO production_json_dataidx_hour.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
       production_json_dataidx_hour_files.properties_json(Properties)
FROM production_json_dataidx_hour_files.day_20140313;

INSERT INTO production_json_dataidx_hour.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
       production_json_dataidx_hour_files.properties_json(Properties)
FROM production_json_dataidx_hour_files.day_20140314;

INSERT INTO production_json_dataidx_hour.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
       production_json_dataidx_hour_files.properties_json(Properties)
FROM production_json_dataidx_hour_files.day_20140315;

INSERT INTO production_json_dataidx_hour.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
       production_json_dataidx_hour_files.properties_json(Properties)
FROM production_json_dataidx_hour_files.day_20140316;

-- =====================================================================================================================
-- Part 3: drop the external tables, the conversion functions and their dataset
-- =====================================================================================================================

DROP EXTERNAL TABLE production_json_dataidx_hour_files.day_20140308;
DROP EXTERNAL TABLE production_json_dataidx_hour_files.day_20140309;
DROP EXTERNAL TABLE production_json_dataidx_hour_files.day_20140310;
DROP EXTERNAL TABLE production_json_dataidx_hour_files.day_20140311;
DROP EXTERNAL TABLE production_json_dataidx_hour_files.day_20140312;
DROP EXTERNAL TABLE production_json_dataidx_hour_files.day_20140313;
DROP EXTERNAL TABLE production_json_dataidx_hour_files.day_20140314;
DROP EXTERNAL TABLE production_json_dataidx_hour_files.day_20140315;
DROP EXTERNAL TABLE production_json_dataidx_hour_files.day_20140316;

DROP FUNCTION production_json_dataidx_hour_files.properties_json;
DROP FUNCTION production_json_dataidx_hour_files.properties_object;
DROP FUNCTION production_json_dataidx_hour_files.duration_json;
DROP FUNCTION production_json_dataidx_hour_files.duration_us;

-- RESTRICT is the default ("If you don't specify either CASCADE or RESTRICT, then the default behavior is RESTRICT"):
-- the statement fails if anything is left in the dataset.
DROP SCHEMA production_json_dataidx_hour_files;
