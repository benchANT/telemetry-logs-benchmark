# setup0

GigaOm's Snowflake queries from Microsoft's repository, with one change: the JSON fields are read from `Properties` directly (`Properties:rowCount`) instead of GigaOm's `PropertiesStruct` helper column, which GigaOm fills after the load. Otherwise, the query files (`query01`-`query19`) are as GigaOm wrote them, and `bootstrap.sql` holds GigaOm's table definition. The queries carry GigaOm's semantic deviations from the ADX queries, which the `.fix` sets correct.

## Tables

The query set runs against GigaOm's table design: `Properties` as VARIANT, `CLUSTER BY (Timestamp, Level, Source, Node, Component)`, in the database `gigaom`.

| File | Purpose |
|---|---|
| `bootstrap.sql` | the original table definition (reference) |
| `schema.sql` | creates `gigaom.public.logs_c` with that definition; no search optimization |
| `ingest.sql` | fills it from the setupB table (`variant_schema_ordered_cluster_day_level_source_hour.public.logs_c`), ordered by timestamp |
| `schema_copy.sql` | zero-copy clone `gigaom_copy` without search optimization |
| `schema_copy_sos.sql` | zero-copy clone `gigaom_copy_sos` with search optimization for the whole table, as in GigaOm's setup |
