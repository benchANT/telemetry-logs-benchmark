-- zero-copy clone of the vanilla table (schema_01.sql), as in schema_20.sql, plus one more search method
-- the same methods as schema_20.sql (and the clustered setupA table, schema_14.sql):
-- EQUALITY(ClientRequestId): Q05's IN list
-- FULL_TEXT on all seven text columns (default analyzer, as in the SEARCH calls of the .search queries);
-- SEARCH only uses FULL_TEXT if it covers every column the call searches (Q04 searches all seven)
-- in addition EQUALITY(Source): the source filters (Source = ... / Source in (...)) of Q06, Q10, Q13, Q15,
-- Q17, Q18 and Q19, which the vanilla table can't prune by clustering
-- compare with schema_20.sql (same methods without EQUALITY(Source)) and schema_19.sql (no search optimization)
-- the search access paths are built in the background; measure only after SHOW TABLES reports
-- search_optimization_progress = 100

create database simple_schema_clone_sos_source
  clone simple_schema;

alter table simple_schema_clone_sos_source.public.logs_c
  add search optimization on
    equality(ClientRequestId);

alter table simple_schema_clone_sos_source.public.logs_c
  add search optimization on
    full_text(Source, Node, Level, Component, ClientRequestId, Message, Properties);

alter table simple_schema_clone_sos_source.public.logs_c
  add search optimization on
    equality(Source);