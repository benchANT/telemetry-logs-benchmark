# setupB.tweaked

Combination of the fastest measured query versions from `setupB.fix`, `setupB.tweak` and `setupB.tweak.2`, created on 2026-10-23. setupA, setupB and setupC.tweaked use the same selection. Same table and schema as setupB.fix: `Properties` VARIANT (JSON), time fields parsed at query time, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. Only the query files differ; schema and ingestion are unchanged.

## Query sources

| Query | Source | Content |
|---|---|---|
| Q01 | setupB.tweak | `Level = 'Warning'` instead of `Collate(Level, '') = 'Warning'` |
| Q02, Q04, Q10 | setupB.tweak (= setupB.fix) | `has` regex without the `ILIKE` pre-filter of `.tweak.2` |
| Q03 | setupB.tweak | `ILIKE` instead of `lower()` / `collate(..., 'en-ci')` |
| Q05, Q06, Q09, Q12, Q16 | setupB.tweak (identical in all three variants) | -- |
| Q07 | setupB.fix | `startswith(Message, collate('exception', 'en-ci'))` (faster than `ILIKE` here) |
| Q08 | setupB.tweak | `Level` instead of `Collate(Level, '')` |
| Q11 | setupB.fix | two scans (faster than the single-scan rewrite of `.tweak`) |
| Q13 | setupB.tweak.2 without its `ILIKE` pre-filter | duration parsed without `regexp_replace` (tweak b of `.tweak.2`); filters as in setupB.tweak |
| Q14, Q15 | setupB.tweak.2 | duration parsed without `regexp_replace` (tweak b) |
| Q17, Q18, Q19 | setupB.tweak | `ILIKE`, VARIANT access after the join (Q17, Q18), fewer columns (Q19); without the CTE pre-filter of `.tweak.2` |

Byte-identical: Q01-Q06, Q08-Q10, Q12 and Q16-Q19 to setupB.tweak; Q07 and Q11 to setupB.fix; Q14 and Q15 to setupB.tweak.2. Q13 is new: setupB.tweak.2's Q13 with the line `and Properties::string ILIKE '%parquet%'` removed.

Selection: for each query, the version with the lowest sum over setupA, setupB and setupC in the runs of 2026-10-23 (`.tweak`: mean of two runs; `.fix` and `.tweak.2`: one run each); see `snowflake/LABOUR_REPORT.md`, sections "Benchmark of the `.tweak` sets", "Repeat runs of the `.tweak` sets" and "Benchmark of the `.tweak.2` sets". For Q13, the `ILIKE` pre-filter (tweak a) was dropped because it brought no gain in any query, including setupC's Q13, which has the pre-filter but not tweak (b). The differences for Q08, Q14 and Q15 are within the run-to-run variation.

## Semantics

Same as setupB.fix, including its known deviations from the ADX originals (see `setupB.fix/README.md`). Every query except Q13 is byte-identical to a query whose result rows matched setupB.fix in the test runs of 2026-10-23. Q13 combines two checked parts (tweak b from setupB.tweak.2 and the filters of setupB.tweak); its result rows still have to be confirmed in a test run.

## Expected effect

Estimated from the per-query means of the runs above: about -534 ms (-2.0%) against setupB.tweak, mostly from Q11. To be confirmed by a benchmark run.

## Associated files

Same as setupB.fix -- the `.tweaked` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_10.sql` | VARIANT Properties schema, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_10.sql` | Loads data with `TRY_PARSE_JSON(properties)` -- no field conversion |

## Benchmark result

Case 22 (2026-10-23/24, three runs; latency = mean of iterations 11-20 of 20): 26,253.5, 26,377.4 and 26,209.4 ms total, average 26,280.1 ms, -2.7% vs setupB.tweak (two-run average, 27,015.6 ms), -9.3% vs setupB.fix and -9.7% vs setupB (Case 09). All result rows match setupB.fix, including the new Q13. Per-query values and analysis: `snowflake/LABOUR_REPORT.md`, section "2026-10-24: The `.tweaked` sets".
