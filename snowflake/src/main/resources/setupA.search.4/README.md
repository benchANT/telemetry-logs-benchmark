# setupA.search.4

`setupA.search` with only Q19 replaced by its single-pass version from `setupA.search.3`, created on 2026-11-10 (user decision after the measurement of `setupA.search.3`, see `snowflake/LABOUR_REPORT.md`, section "2026-11-10: `setupA.fix.2` and `setupA.search.3`"). Of the four single-pass rewrites, only Q19 was clearly faster (-200 ms, -13.7%); Q18 was clearly slower, Q15 and Q17 within the variation. Same table and schema as setupA.search; intended for the search-optimized clone `simple_schema_ordered_cluster_day_level_source_hour_clone_sos` (`schema_14.sql`).

## Changes vs setupA.search (1 query)

| Query | setupA.search | setupA.search.4 (= setupA.search.3) |
|---|---|---|
| Q19 | join of `Downloading` and `IngestionCompletion` (CTEs on `Data`) on `Path`, with different `ClientRequestId` | no join: per path, downloads x completions minus the pairs of the same request; summed over the paths |

Byte-identical (`cmp`): Q01-Q18 to setupA.search, Q19 to setupA.search.3. Why Q19 returns the same result, including the NULL cases: README of `setupA.search.3`.

## Associated files

Same as setupA.search -- only the query files differ.

| File | Purpose |
|---|---|
| `schema_08.sql` | VARCHAR Properties schema, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_08.sql` | Loads data with raw JSON strings in VARCHAR Properties |
| `schema_14.sql` | Zero-copy clone `simple_schema_ordered_cluster_day_level_source_hour_clone_sos` with `EQUALITY(ClientRequestId)` + `FULL_TEXT` on the seven text columns |

## Benchmark result

2026-11-10 evening, one run, Gen1 Small (`GEN1_SMALL_DEFAULT`), server version 10.41.100, on `simple_schema_ordered_cluster_day_level_source_hour_clone_sos`, batch `2026-11-10_17-23-07` in `results/snowflake/1TB_4cores-16GB-3replicas-calibration-S_Gen1/`, with setupA.search and setupA.search.3 in one session (latency = mean of iterations 11-20):

- Total 16,940.9 ms against 16,905.3 ms for setupA.search (+36 ms, +0.2%): a tie.
- Q19: 1,258.3 ms against 1,419.3 ms (-161 ms, -11.3%). The 18 queries that are byte-identical to setupA.search add up to +197 ms (single queries up to ±83 ms), which hides the gain.
- Every execution of every query returned the same rows as setupA.search in the same batch.

Conclusion (user, 2026-11-10): in the best configuration, the single-pass versions don't pay off on Snowflake; the gain of the single-pass Q19 (-70 to -200 ms in three measurements) is below the run-to-run variation of the total. setupA.search remains the query set of the best configuration. See `snowflake/LABOUR_REPORT.md`, section "2026-11-10 (evening): `setupA.search`, `setupA.search.3` and `setupA.search.4` in one session".
