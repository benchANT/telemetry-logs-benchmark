-- The basic.logs layout (schema_00.sql: partitioned by day, no cluster key) with
--   (a) a search index on the columns whose data an index can serve, chosen by properties of the data, not by the
--       queries (end of this file; created after the load), and
--   (b) Properties as JSON, durations inside it as integers (whole microseconds), as in schema_17.sql.
-- Order: this file up to the table, ingest_18.sql (load directly from the data files, in file order), then the search
-- index at the end of this file.
-- JSON type (documentation, "Work with JSON data in GoogleSQL"): no partitioning, clustering, GROUP BY, ORDER BY or
-- comparisons on JSON values; no declared structure: on ingestion, JSON is shredded into virtual columns automatically.

CREATE SCHEMA IF NOT EXISTS production_json_dataidx OPTIONS (
  location = 'europe-west3',
  storage_billing_model = 'PHYSICAL',
  max_time_travel_hours = 48
);

CREATE TABLE production_json_dataidx.logs (
  Timestamp TIMESTAMP,
  Source STRING,
  Node STRING,
  Level STRING,
  Component STRING,
  ClientRequestId STRING,
  Message STRING,
  Properties JSON
)
PARTITION BY TIMESTAMP_TRUNC(Timestamp, DAY);

-- Search index on the columns chosen by the data. Run this statement only some time after the last INSERT of
-- ingest_18.sql: an index created minutes after a fill can stay below full coverage until it is recreated.
--
-- How the index works ("Manage search indexes"): "Internally, BigQuery tables are organized into files. When you create
-- an index, BigQuery creates a mapping from tokens to the files that contain those tokens." A query "scans all of the
-- files that contain the tokens", so the index can only skip files in which a value doesn't occur. Best practices
-- there: "Don't index columns that contain only a very small number of unique values." and "Be careful when creating a
-- search index on ALL COLUMNS."
--
-- Data facts (distinct values counted on the loaded data). A block
-- is 8,192 consecutive rows of one data file. The files are clustered by source and hour: one source and one clock
-- hour per file, at most 100,000 rows, sorted by Timestamp. Whether BigQuery's storage files keep the rows of a data
-- file together is a property of the load, not of the data; not documented.
--   Indexed:
--   - Source: 100 values; one source per data file and block. Indexed although the count is small: its values come in
--     long runs, so files of other sources can be skipped as far as the load keeps them apart.
--   - Level: 4 values; Information and Warning in every block, but Error in about 54% of the blocks (78% of the files)
--     and Critical in 0.7% of the blocks (6.5% of the files), concentrated in the time spans of failed sessions.
--     Indexed for the rare values, against the best practice above.
--   - ClientRequestId: 1,521,552 values (estimate 1,536,871), one per session; 67 to 5,359 rows each, within one source
--     and at most 57 minutes, in 1 to 5 data files; about 31 per block.
--   - Message: free text from machine-generated logs, about 164 million distinct values; 96% from seven templates,
--     URLs and alerts unique; words of rare row classes (exceptions, alerts, status texts) only in those rows.
--   - Properties: JSON, 96% SQL NULL; about 4.5 million distinct non-empty values, one per session. Indexed: its string
--     values (format, 4 values; the URLs of the arrays); the numbers inside it aren't (data_types default ['STRING']).
--   Not indexed:
--   - Node: 1,000 values, uniform; 996 to 1,000 of them in every block: no file the index could skip.
--   - Component: 132 values; 131 or 132 in every block: no file the index could skip.
--   - Timestamp: nearly one value per row (estimate 4,069,386,697 for 4,091,441,279 rows). For indexed timestamps, the
--     search page lists only = and IN as eligible predicates ("Optimize with numeric predicates"), i.e. point lookups
--     of single values; the day partitions prune by time, as in the plain setup.
--   Options:
--   - LOG_ANALYZER (the default, named explicitly): "This analyzer works well for machine generated logs and has
--     special rules around tokens commonly found in observability data" (search index page). It splits at a fixed list
--     of delimiters, among them - and _ (a GUID becomes five tokens, a file name in a URL becomes source, session
--     number and file number), and lower-cases ASCII. Serves SEARCH, =, IN, LIKE 'prefix%', STARTS_WITH, ENDS_WITH
--     and LOWER/UPPER(col) = literal. "You can create only one search index per base table", and the analyzer is an
--     option of the whole index.
--   - default_index_column_granularity = 'COLUMN' (the default is 'GLOBAL'): "BigQuery only scans the files in which
--     the word ... appears in the [searched] column". Tokens are shared between columns: each component name occurs
--     as a token in about 0.64% of the messages, node tokens in about 0.08% each, and the source name in the file
--     names of the URLs. Up to 63 such columns per table (quotas page); here five.
-- The index is built in the background; measure only once its coverage_percentage in INFORMATION_SCHEMA.SEARCH_INDEXES
-- is 100 and last_refresh_time is after the last INSERT.

CREATE SEARCH INDEX logs_idx_data
ON production_json_dataidx.logs (Source, Level, ClientRequestId, Message, Properties)
OPTIONS (analyzer = 'LOG_ANALYZER', default_index_column_granularity = 'COLUMN');
