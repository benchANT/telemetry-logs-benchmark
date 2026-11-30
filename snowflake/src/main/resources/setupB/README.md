# setupB

Queries operating on `Properties` as a **VARIANT (JSON)** column, without time field optimization.

This is a minimal port from `setupA`: `PARSE_JSON(Properties)` calls are removed (the column is already VARIANT), and `regexp_like(Properties, ...)` becomes `regexp_like(Properties::string, ...)` since VARIANT must be explicitly cast to string for regex operations.

Time fields remain as strings in `[D.]HH:MM:SS.fffffff` format and are parsed at query time -- same as setupA.

## Associated files

| File | Purpose |
|------|---------|
| `schema_10.sql` | VARIANT Properties schema, `CLUSTER BY (day, level, source, hour)` |
| `ingest_10.sql` | Loads data with `TRY_PARSE_JSON(properties)` -- no field conversion |

## Benchmark result

Case 09 Run 1: ~29,095.5 ms total (essentially flat vs Case 08 baseline at 29,133.6 ms). Q13 regressed +30.2% due to `regexp_like(Properties::string, ...)` overhead.
