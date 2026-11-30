-- zero-copy clone of the query-unaware table (schema_23.sql / ingest_23.sql) with search optimization on
-- all text columns: FULL_TEXT on the seven text columns, DEFAULT_ANALYZER (the analyzer of the SEARCH calls;
-- SEARCH only uses the access path if the analyzers match and the access path covers every column the
-- call searches); per the documentation, FULL_TEXT serves only SEARCH and SEARCH_IP
-- the search access paths are built in the background; measure only after SHOW TABLES reports
-- search_optimization_progress = 100 and DESCRIBE SEARCH OPTIMIZATION reports active = true

use role sysadmin;

create database production_variant_full_text
  clone production_variant;

alter table production_variant_full_text.public.logs_c
  add search optimization on
    full_text(Source, Node, Level, Component, ClientRequestId, Message, Properties,
              analyzer => 'DEFAULT_ANALYZER');
