# setupC.tweaked

Combination of the fastest measured query versions from `setupC.fix`, `setupC.tweak` and `setupC.tweak.2`. setupA, setupB and setupC.tweaked use the same selection. Same table and schema as setupC.fix: `Properties` VARIANT (JSON) with `duration`/`cpuTime`/`downloadDuration` converted to integer microseconds at ingestion time, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. Only the query files differ; schema and ingestion are unchanged.

## Query sources

| Query | Source | Content |
|---|---|---|
| Q01 | setupC.tweak | `Level = 'Warning'` instead of `Collate(Level, '') = 'Warning'` |
| Q02, Q04, Q10 | setupC.tweak (= setupC.fix) | `has` regex without the `ILIKE` pre-filter of `.tweak.2` |
| Q03 | setupC.tweak | `ILIKE` instead of `lower()` / `collate(..., 'en-ci')` |
| Q05, Q06, Q09, Q12, Q16 | setupC.tweak (identical in all three variants) | -- |
| Q07 | setupC.fix | `startswith(Message, collate('exception', 'en-ci'))` (faster than `ILIKE` here) |
| Q08 | setupC.tweak | `Level` instead of `Collate(Level, '')` |
| Q11 | setupC.fix | two scans (faster than the single-scan rewrite of `.tweak`) |
| Q13 | setupC.tweak.2 without its `ILIKE` pre-filter, i.e. setupC.tweak | setupC reads the durations as integers, so tweak (b) doesn't apply |
| Q14, Q15 | setupC.tweak.2 (= setupC.tweak) | tweak (b) doesn't apply in setupC |
| Q17, Q18, Q19 | setupC.tweak | `ILIKE`, VARIANT access after the join (Q17, Q18), fewer columns (Q19); without the CTE pre-filter of `.tweak.2` |

In setupC the selection reduces to setupC.tweak with Q07 and Q11 from setupC.fix: all other queries are byte-identical to setupC.tweak.

Selection: the same as for setupA.tweaked and setupB.tweaked. For each query, the version with the lowest latency summed over setupA, setupB and setupC; Q13 takes no `ILIKE` pre-filter (tweak a), because (a) made Q01 and Q10 slower.

## Semantics

Same as setupC.fix, including its known deviations from the ADX originals (see `setupC.fix`). Every query is byte-identical to a query of setupC.fix or setupC.tweak.

## Associated files

The `.tweaked` set only replaces the query files. It ran on the setupC table and on a second setupC table with the same rows and the same clustering key.

| File | Purpose |
|---|---|
| `schema_11.sql` | setupC table: `Properties` as `VARIANT`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_11.sql` | fills it from the base table in time order, with `TRY_PARSE_JSON` and the conversion of the time strings to integer microseconds (`OBJECT_INSERT` with `update_flag=true`, `COALESCE` fallback) |
| `schema_12.sql`, `ingest_12.sql` | second setupC table: same table definition in a second database, filled from the setupC table in time order |
