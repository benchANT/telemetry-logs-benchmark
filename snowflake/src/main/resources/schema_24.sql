-- Production evaluation (EVALUATION_METHODOLOGY.md, Section 10), indexed out-of-the-box setup, part (a):
-- zero-copy clone of production_variant (schema_23.sql / ingest_23.sql) with a search index:
-- FULL_TEXT on all seven text columns, DEFAULT_ANALYZER (the analyzer of the SEARCH calls; SEARCH only
-- uses the access path if the analyzers match and the access path covers every column the call searches).
-- FULL_TEXT only, no EQUALITY (decision of 2026-11-14: configuration A first; EQUALITY waits for the
-- customer's feedback and would get a clone of its own). Per the documentation, FULL_TEXT serves only
-- SEARCH and SEARCH_IP; in the calibration it also pruned Source IN (...) (lab report, section
-- 2026-11-09; undocumented).
-- Run after the load checks of ingest_23.sql. Measure only after SHOW TABLES reports
-- search_optimization_progress = 100 and DESCRIBE SEARCH OPTIMIZATION reports active = true.

use role sysadmin;

-- optional: cost estimate before the build (build credits and size of the access path)
select parse_json(system$estimate_search_optimization_costs(
         'production_variant.public.logs_c',
         'FULL_TEXT(Source, Node, Level, Component, ClientRequestId, Message, Properties)')) as estimate;

create database production_variant_full_text
  clone production_variant;

alter table production_variant_full_text.public.logs_c
  add search optimization on
    full_text(Source, Node, Level, Component, ClientRequestId, Message, Properties,
              analyzer => 'DEFAULT_ANALYZER');

-- build progress and configuration
show tables like 'LOGS_C' in schema production_variant_full_text.public;
describe search optimization on production_variant_full_text.public.logs_c;
