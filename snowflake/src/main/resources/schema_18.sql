-- zero-copy clone of the second setupC table (schema_12.sql / ingest_12.sql), plus search optimization;
-- shares the table's micro-partitions, so the layout is the same
-- EQUALITY(ClientRequestId): Q05's IN list
-- FULL_TEXT on all seven text columns (default analyzer, as in the SEARCH calls of the .search queries);
-- SEARCH only uses FULL_TEXT if it covers every column the call searches (Q04 searches all seven)
-- the search access paths are built in the background; measure only after SHOW TABLES reports
-- search_optimization_progress = 100

create database variant_schema_time_opt_ordered_cluster_day_level_source_hour_2_clone_sos
  clone variant_schema_time_opt_ordered_cluster_day_level_source_hour_2;

alter table variant_schema_time_opt_ordered_cluster_day_level_source_hour_2_clone_sos.public.logs_c
  add search optimization on
    equality(ClientRequestId);

alter table variant_schema_time_opt_ordered_cluster_day_level_source_hour_2_clone_sos.public.logs_c
  add search optimization on
    full_text(Source, Node, Level, Component, ClientRequestId, Message, Properties);
