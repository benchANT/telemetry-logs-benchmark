# setupA

Queries operating on `Properties` as a **VARCHAR (String)** column.

The `Properties` column contains raw JSON text. Queries use `PARSE_JSON(Properties)` to parse it at query time, then access fields via colon syntax (e.g., `JProperties:rowCount`, `JProperties:duration`).

Time fields (`duration`, `cpuTime`, `downloadDuration`) are stored as strings in the format `[D.]HH:MM:SS.fffffff`. Queries parse these at runtime using `startswith`, `regexp_replace`, `to_time`, and `timediff`.

## Associated files

| File | Purpose |
|------|---------|
| `schema_01.sql` - `schema_09.sql` | Various VARCHAR Properties schemas with different cluster keys |
| `ingest_01.sql` - `ingest_08.sql` | Ingestion scripts loading raw JSON strings into VARCHAR Properties |

## Benchmark baseline

Case 08 (`schema_08.sql` + `ingest_08.sql`): `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` -- 29,133.6 ms average across 19 queries (2 runs).
