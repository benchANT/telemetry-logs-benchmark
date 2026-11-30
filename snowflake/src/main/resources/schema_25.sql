-- zero-copy clone of the query-unaware table (schema_23.sql / ingest_23.sql) with data-driven search
-- optimization: an access path only where the distribution of the values in the loaded table lets it
-- skip micro-partitions that the min/max metadata can't rule out
--   EQUALITY(Source)          100 values; a source spreads over about ten times its share of rows in
--                             micro-partitions, and an access path scans 63-84% fewer micro-partitions
--                             than min/max leaves. Far below Snowflake's guideline of about 100,000
--                             distinct values or more, but justified by this locality.
--   EQUALITY(ClientRequestId) about 1.5 million values, each in 1-3 micro-partitions; min/max can't prune it.
--   FULL_TEXT(Message, Properties), DEFAULT_ANALYZER
--                             term search in the log text and the JSON documents; DEFAULT_ANALYZER is
--                             the analyzer of a SEARCH call that names none.
--   No access path on Timestamp (min/max per micro-partition; the load keeps the order of the files),
--   Level (Error rows in every micro-partition; min/max already prunes Critical exactly), Node and
--   Component (all values in every micro-partition).
-- SEARCH uses the FULL_TEXT access path only if the analyzers match and the access path covers every
-- column the call searches; a SEARCH over all seven columns (Q04 of prod.idx) is evaluated without it.
-- the search access paths are built in the background; measure only after SHOW TABLES reports
-- search_optimization_progress = 100 and DESCRIBE SEARCH OPTIMIZATION reports active = true

use role sysadmin;

create database production_variant_dataidx
  clone production_variant;

alter table production_variant_dataidx.public.logs_c
  add search optimization on
    equality(Source, ClientRequestId),
    full_text(Message, Properties, analyzer => 'DEFAULT_ANALYZER');
