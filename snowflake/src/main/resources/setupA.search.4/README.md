# setupA.search.4

`setupA.search` with only Q19 replaced by its single-pass version from `setupA.search.3`, the only one of the four single-pass rewrites that was clearly faster than in setupA.search. Same table design as setupA.search; the set runs on the search-optimized clone of the setupA table (`schema_14.sql`).

## Changes vs setupA.search (1 query)

| Query | setupA.search | setupA.search.4 (= setupA.search.3) |
|---|---|---|
| Q19 | join of `Downloading` and `IngestionCompletion` (CTEs on `Data`) on `Path`, with different `ClientRequestId` | no join: per path, downloads x completions minus the pairs of the same request; summed over the paths |

Byte-identical: Q01-Q18 to setupA.search, Q19 to setupA.search.3. Why Q19 returns the same result, including the NULL cases: see `setupA.search.3`.

## Associated files

Only the query files differ from setupA.search.

| File | Purpose |
|---|---|
| `schema_08.sql`, `ingest_08.sql` | setupA table: `Properties` as `VARCHAR`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`, filled from the base table in time order |
| `schema_14.sql` | zero-copy clone of the setupA table, with `EQUALITY(ClientRequestId)` and `FULL_TEXT` on the seven text columns (the table this set runs on) |
