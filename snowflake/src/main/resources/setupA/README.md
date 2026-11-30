# setupA

Queries operating on `Properties` as a **VARCHAR (String)** column.

The `Properties` column contains raw JSON text. Queries use `PARSE_JSON(Properties)` to parse it at query time, then access fields via colon syntax (e.g., `JProperties:rowCount`, `JProperties:duration`).

Time fields (`duration`, `cpuTime`, `downloadDuration`) are stored as strings in the format `[D.]HH:MM:SS.fffffff`. Queries parse these at runtime using `startswith`, `regexp_replace`, `to_time`, and `timediff`.

## Associated files

The query files run on any table with these columns; the set ran on the following tables. Apart from the base table, all are filled from the base table in time order.

| File | Purpose |
|---|---|
| `schema_01.sql`, `ingest_01.sql` | base table: no clustering key, loaded in the order of the input files |
| `schema_02.sql`, `ingest_02.sql` | no clustering key |
| `schema_03.sql`, `ingest_03.sql` | `CLUSTER BY (DATE_TRUNC('day', timestamp))` |
| `schema_04.sql`, `ingest_04.sql` | `CLUSTER BY (DATE_TRUNC('day', timestamp), level)` |
| `schema_05.sql`, `ingest_05.sql` | `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source)` |
| `schema_06.sql`, `ingest_06.sql` | `CLUSTER BY (DATE_TRUNC('day', timestamp), level, DATE_TRUNC('hour', timestamp), source)` |
| `schema_07.sql`, `ingest_07.sql` | `CLUSTER BY (DATE_TRUNC('day', timestamp), source, DATE_TRUNC('hour', timestamp), level)` |
| `schema_08.sql`, `ingest_08.sql` | setupA table: `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
