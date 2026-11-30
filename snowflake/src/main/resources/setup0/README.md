# setup0

Starting point inherited from an earlier project.

**Do not modify the query files (`query01`-`query19`) or `bootstrap.sql`.** They are the reference baseline: GigaOm's Snowflake queries (`setup.Github`), with the JSON fields read from `Properties` directly (`Properties:rowCount`) instead of GigaOm's `PropertiesStruct` helper column. They carry GigaOm's semantic deviations from the ADX queries, which the `.fix` sets correct (`snowflake/LABOUR_REPORT.md`, "Comparison to GigaOm Results" and "2026-10-23: Review of the `.fix` query sets").

## Use in step 1 (reproducing GigaOm's setup)

The query set runs against GigaOm's table design: `Properties` as VARIANT, `CLUSTER BY (Timestamp, Level, Source, Node, Component)`, in the database `gigaom`.

| File | Purpose |
|---|---|
| `bootstrap.sql` | the original table definition (reference) |
| `schema.sql` | creates `gigaom.public.logs_c` with that definition; no search optimization |
| `ingest.sql` | fills it from the setupB table (`variant_schema_ordered_cluster_day_level_source_hour.public.logs_c`), ordered by timestamp |
| `schema_copy.sql` | zero-copy clone `gigaom_copy` without search optimization (reference for the search optimization test) |
| `schema_copy_sos.sql` | zero-copy clone `gigaom_copy_sos` with search optimization for the whole table, as in GigaOm's setup |

## Benchmark results

Latency = mean of iterations 11-20 of 20; total = sum over the 19 queries.

| Run | Table | Total (ms) |
|---|---|---:|
| `2026-10-22_21-58-42` (Case 13, before the Enterprise upgrade) | `gigaom` | 206,929.4 |
| `2026-10-26_08-45-57` (after the upgrade) | `gigaom` | 235,488.1 |
| `2026-10-26_08-45-57` | `gigaom_copy` | 234,228.5 |
| `2026-10-26_08-45-57` | `gigaom_copy_sos` | 194,035.0 |

Search optimization for the whole table (`EQUALITY` on the seven columns except `Properties`; build 0.64 credits; access path 35.1 GB) saves 17.2% against the clone without it in the same session, mostly in Q05 and in the queries that filter on sources over several days. Runs after the upgrade are about 14% slower on this table, so they are compared only with each other. Details: `snowflake/LABOUR_REPORT.md`, sections "2026-10-23: setup0 on the GigaOm schema, without search optimization (Case 13)" and "2026-10-26: setup0 on the GigaOm schema, with search optimization as in GigaOm's setup".
