# setupB

Queries operating on `Properties` as a **VARIANT (JSON)** column, without time field optimization.

This is a minimal port from `setupA`: `PARSE_JSON(Properties)` calls are removed (the column is already VARIANT), and `regexp_like(Properties, ...)` becomes `regexp_like(Properties::string, ...)` since VARIANT must be explicitly cast to string for regex operations.

Time fields remain as strings in `[D.]HH:MM:SS.fffffff` format and are parsed at query time -- same as setupA.

## Associated files

| File | Purpose |
|---|---|
| `schema_10.sql` | setupB table: `Properties` as `VARIANT`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_10.sql` | fills it from the base table in time order, with `TRY_PARSE_JSON(properties)`; no field conversion |
