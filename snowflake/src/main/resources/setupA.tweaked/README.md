# setupA.tweaked

Combination of the fastest measured query versions from `setupA.fix`, `setupA.tweak` and `setupA.tweak.2`, created on 2026-10-23. setupA, setupB and setupC.tweaked use the same selection. Same table and schema as setupA.fix: `Properties` VARCHAR + query-time `PARSE_JSON`, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. Only the query files differ; schema and ingestion are unchanged.

## Query sources

| Query | Source | Content |
|---|---|---|
| Q01 | setupA.tweak | `Level = 'Warning'` instead of `Collate(Level, '') = 'Warning'` |
| Q02, Q04, Q10 | setupA.tweak (= setupA.fix) | `has` regex without the `ILIKE` pre-filter of `.tweak.2` |
| Q03 | setupA.tweak | `ILIKE` instead of `lower()` / `collate(..., 'en-ci')` |
| Q05, Q06, Q09, Q12, Q16 | setupA.tweak (identical in all three variants) | -- |
| Q07 | setupA.fix | `startswith(Message, collate('exception', 'en-ci'))` (faster than `ILIKE` here) |
| Q08 | setupA.tweak | `Level` instead of `Collate(Level, '')` |
| Q11 | setupA.fix | two scans (faster than the single-scan rewrite of `.tweak`) |
| Q13 | setupA.tweak.2 without its `ILIKE` pre-filter | duration parsed without `regexp_replace` (tweak b of `.tweak.2`); filters as in setupA.tweak |
| Q14, Q15 | setupA.tweak.2 | duration parsed without `regexp_replace` (tweak b) |
| Q17, Q18, Q19 | setupA.tweak | `ILIKE`, `PARSE_JSON` after the join (Q17, Q18), fewer columns (Q19); without the CTE pre-filter of `.tweak.2` |

Byte-identical: Q01-Q06, Q08-Q10, Q12 and Q16-Q19 to setupA.tweak; Q07 and Q11 to setupA.fix; Q14 and Q15 to setupA.tweak.2. Q13 is new: setupA.tweak.2's Q13 with the line `and Properties ILIKE '%parquet%'` removed.

Selection: for each query, the version with the lowest sum over setupA, setupB and setupC in the runs of 2026-10-23 (`.tweak`: mean of two runs; `.fix` and `.tweak.2`: one run each); see `snowflake/LABOUR_REPORT.md`, sections "Benchmark of the `.tweak` sets", "Repeat runs of the `.tweak` sets" and "Benchmark of the `.tweak.2` sets". For Q13, the `ILIKE` pre-filter (tweak a) was dropped because it brought no gain in any query, including setupC's Q13, which has the pre-filter but not tweak (b). The differences for Q08, Q14 and Q15 are within the run-to-run variation.

## Semantics

Same as setupA.fix, including its known deviations from the ADX originals (see `setupA.fix/README.md`). Every query except Q13 is byte-identical to a query whose result rows matched setupA.fix in the test runs of 2026-10-23. Q13 combines two checked parts (tweak b from setupA.tweak.2 and the filters of setupA.tweak); its result rows still have to be confirmed in a test run.

## Expected effect

Estimated from the per-query means of the runs above: about -565 ms (-2.1%) against setupA.tweak, mostly from Q11. To be confirmed by a benchmark run.

## Associated files

Same as setupA.fix -- the `.tweaked` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_08.sql` | VARCHAR Properties schema, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_08.sql` | Loads data with raw JSON strings in VARCHAR Properties |

## Benchmark result

Case 21 (2026-10-23/24, three runs; latency = mean of iterations 11-20 of 20): 26,369.3, 26,410.0 and 26,110.2 ms total, average 26,296.5 ms, -2.8% vs setupA.tweak (two-run average, 27,063.7 ms), -11.1% vs setupA.fix and -9.8% vs setupA (Case 08 average). All result rows match setupA.fix, including the new Q13. Per-query values and analysis: `snowflake/LABOUR_REPORT.md`, section "2026-10-24: The `.tweaked` sets".
