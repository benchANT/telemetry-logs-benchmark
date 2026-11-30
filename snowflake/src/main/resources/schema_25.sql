-- Production evaluation (EVALUATION_METHODOLOGY.md, Section 10), indexed out-of-the-box setup, part (a):
-- configuration C, the data-based index (decision of 2026-11-16). Zero-copy clone of production_variant
-- (schema_23.sql / ingest_23.sql), so that configuration A (schema_24.sql, production_variant_full_text)
-- stays measurable.
--
-- Indexes follow the data, not the queries (rule of 2026-11-15). Data facts: DATA_PROPERTIES.md; layout of
-- the loaded table: lab report, section "2026-11-16: Production: layout probes for a data-based index".
--   EQUALITY(Source)          100 values, but about one micro-partition per file and about ten sources per
--                             micro-partition; the index scans 63-84% fewer micro-partitions than min/max.
--                             Against Snowflake's guideline of about 100,000 distinct values or more,
--                             justified by the measured locality.
--   EQUALITY(ClientRequestId) 1,521,552 values, one session each; 1-3 micro-partitions per request ID.
--   FULL_TEXT(Message, Properties), DEFAULT_ANALYZER
--                             term search in the log text and the JSON documents; DEFAULT_ANALYZER ignores
--                             case and splits the file names at '_' (tens of thousands of terms instead of
--                             about 83 million).
--   No index on Timestamp (min/max per micro-partition; the load keeps the hour order), Level (Error rows in
--   every micro-partition; min/max already prunes Critical exactly), Node and Component (all values in every
--   micro-partition).
-- SEARCH uses the FULL_TEXT access path only if the analyzers match and the access path covers every column
-- the call searches; a SEARCH over all seven columns (Q04 of prod.idx) is evaluated without it.
-- Run after the load checks of ingest_23.sql. Measure only after SHOW TABLES reports
-- search_optimization_progress = 100 and DESCRIBE SEARCH OPTIMIZATION reports active = true.

use role sysadmin;

-- optional: cost estimate before the build (run on 2026-11-16: 0.682646 credits, 0.000182 TB per month)
select parse_json(system$estimate_search_optimization_costs(
         'production_variant.public.logs_c',
         'EQUALITY(Source, ClientRequestId), FULL_TEXT(Message, Properties)')) as estimate;

create database production_variant_dataidx
  clone production_variant;

alter table production_variant_dataidx.public.logs_c
  add search optimization on
    equality(Source, ClientRequestId),
    full_text(Message, Properties, analyzer => 'DEFAULT_ANALYZER');

-- build progress and configuration
show tables like 'LOGS_C' in schema production_variant_dataidx.public;
describe search optimization on production_variant_dataidx.public.logs_c;
