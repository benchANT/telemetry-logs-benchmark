# setupC.tweaked

Combination of the fastest measured query versions from `setupC.fix`, `setupC.tweak` and `setupC.tweak.2`, created on 2026-10-23. setupA, setupB and setupC.tweaked use the same selection. Same table and schema as setupC.fix: `Properties` VARIANT (JSON) with `duration`/`cpuTime`/`downloadDuration` converted to integer microseconds at ingestion time, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. Only the query files differ; schema and ingestion are unchanged.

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

Selection: for each query, the version with the lowest sum over setupA, setupB and setupC in the runs of 2026-10-23 (`.tweak`: mean of two runs; `.fix` and `.tweak.2`: one run each); see `snowflake/LABOUR_REPORT.md`, sections "Benchmark of the `.tweak` sets", "Repeat runs of the `.tweak` sets" and "Benchmark of the `.tweak.2` sets". For Q13, the `ILIKE` pre-filter (tweak a) was dropped because it brought no gain in any query, including setupC's own Q13.

## Semantics

Same as setupC.fix, including its known deviations from the ADX originals (see `setupC.fix/README.md`). Every query is byte-identical to a query whose result rows matched setupC.fix in the test runs of 2026-10-23.

## Expected effect

Estimated from the per-query means of the runs above: about -600 ms (-2.1%) against setupC.tweak, mostly from Q11. To be confirmed by a benchmark run.

## Associated files

Same as setupC.fix -- the `.tweaked` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_11.sql` | VARIANT Properties schema, same cluster key as schema_10, database `variant_schema_time_opt_ordered_cluster_day_level_source_hour` |
| `ingest_11.sql` | `TRY_PARSE_JSON` + in-place time string to INT microseconds conversion using `OBJECT_INSERT` with `update_flag=true` and `COALESCE` fallback |
| `schema_12.sql`, `ingest_12.sql` | rebuild test (Case 27): same table definition in database `variant_schema_time_opt_ordered_cluster_day_level_source_hour_retry`, filled with a copy of all rows of the setupC table (`ORDER BY timestamp`) |

## Benchmark result

Case 23 (2026-10-24, three runs; latency = mean of iterations 11-20 of 20): 27,720.9, 27,546.0 and 27,192.1 ms total, average 27,486.3 ms, -2.5% vs setupC.tweak (two-run average, 28,181.5 ms), -8.0% vs setupC.fix and -8.7% vs setupC (Case 10). All result rows match setupC.fix. Per-query values and analysis: `snowflake/LABOUR_REPORT.md`, section "2026-10-24: The `.tweaked` sets".

Rebuilt table (`_retry`, same rows and cluster key), Case 27 (2026-10-24, one run, `2026-10-24_22-47-02`): 25,941.8 ms total. Q02 3,211.6 ms instead of 4,775.5 ms (30 instead of 41 scanned partitions); the other 18 queries 19.4 ms more in sum. All result rows match setupC.fix. The old table's Q02 penalty was its layout, not setupC's schema; see `snowflake/LABOUR_REPORT.md`, section "2026-10-24: setupC rebuilt (`_retry`)".

`_retry`, run 2 (2026-10-25, `2026-10-25_11-48-45`): 26,010.5 ms total; mean of both runs 25,976.2 ms. Q02 2,703.7 ms (same 30 partitions as in run 1), the other 18 queries 576.6 ms more than in run 1. See `snowflake/LABOUR_REPORT.md`, section "2026-10-25: Repeat runs".
