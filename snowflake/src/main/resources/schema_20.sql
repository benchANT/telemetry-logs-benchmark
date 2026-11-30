-- zero-copy clone of the base table (schema_01.sql / ingest_01.sql: VARCHAR Properties, no clustering key,
-- rows in the order of the input files), plus search optimization; shares the table's micro-partitions
-- same methods as for the clustered setupA table (schema_14.sql):
-- EQUALITY(ClientRequestId): Q05's IN list
-- FULL_TEXT on all seven text columns (default analyzer, as in the SEARCH calls of the .search queries);
-- SEARCH only uses FULL_TEXT if it covers every column the call searches (Q04 searches all seven)
-- the search access paths are built in the background; measure only after SHOW TABLES reports
-- search_optimization_progress = 100

create database simple_schema_clone_sos
  clone simple_schema;

alter table simple_schema_clone_sos.public.logs_c
  add search optimization on
    equality(ClientRequestId);

alter table simple_schema_clone_sos.public.logs_c
  add search optimization on
    full_text(Source, Node, Level, Component, ClientRequestId, Message, Properties);