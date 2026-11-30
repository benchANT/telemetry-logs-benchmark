# setupA.search.3

`setupA.search` (the best configuration so far) with single-pass versions of Q15, Q17, Q18 and Q19, created on 2026-11-10 (decision of the user on the open items, see `snowflake/LABOUR_REPORT.md`, sections "2026-11-10: decisions on the open items" and "Future work"). Goal: further improve the best configuration. Same table and schema as setupA.search: `Properties` VARCHAR + query-time `PARSE_JSON`, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`; intended for the search-optimized clone `simple_schema_ordered_cluster_day_level_source_hour_clone_sos` (`schema_14.sql`).

## Changes vs setupA.search (4 queries)

In setupA.search, each of the four queries builds an intermediate result in a CTE and uses it twice. Q15 uses `MyEvents` for the top nodes and for the final aggregation. Q17 and Q18 join two filtered uses of `Data` on `ClientRequestId`. Q19 joins `Downloading` and `IngestionCompletion` on the extracted path. Whether Snowflake evaluates a CTE used twice once or twice isn't documented. The versions here read the table once and use no CTE, no self-join and no `IN (subquery)`. Filters, extraction expressions and output columns are those of setupA.search; all other files are byte-identical to setupA.search.

| Query | setupA.search | setupA.search.3 |
|---|---|---|
| Q15 | `TopNodesByCPU` (max per `Node`, top 10) + `Node in (select Node from TopNodesByCPU)` | one grouping per (`time_bin`, `Node`) with `avg` and `max`; `max(...) over (partition by Node)` gives the node maximum; `dense_rank() over (order by NodeMaxCPU desc nulls last, Node desc nulls last) <= 10` |
| Q17 | `Data2` (distinct table, request) joined with the completion rows of `Data` | one scan of command and completion rows; per request (window over `ClientRequestId`) the sum of `rowCount` of its completions and their number; distinct (request, table) of the command rows of requests with completions; sum per table |
| Q18 | as Q17, grouped by `Format` and table | one scan; grouping per (request, command or completion, table, `Format`); `array_agg(table) over (partition by ClientRequestId)` attaches the request's distinct tables to its completion groups; `lateral flatten` expands them; sum per (`Format`, table) |
| Q19 | join of downloads and completions on `Path` with different `ClientRequestId` | no join: per path, downloads x completions minus the pairs of the same request (sum over the requests of downloads x completions); summed over the paths |

## Why the results are the same

- **Q15.** Per node, the maximum of the bin maxima is the node's maximum. Each node has its own (`NodeMaxCPU`, `Node`) pair, so `dense_rank` numbers the nodes in the order of `TopNodesByCPU` (`MaxCPU desc nulls last, Node desc nulls last`), and rank <= 10 keeps the same 10 nodes as `limit 10`. A NULL `Node` takes part in the ranking as in `TopNodesByCPU`, but `NULL in (...)` is never true, so its rows are removed at the end (`Node is not null`). The averages are computed over the same rows.
- **Q17.** In the join, every completion row of a request counts once for each distinct table of that request. The sum per table is therefore the sum, over the requests with that table, of the request's completion `rowCount`s. Requests without completions or without commands don't contribute, as in the inner join. A NULL `ClientRequestId` never joins, so those rows are filtered out in the scan. A table name the regex can't extract is NULL in both versions and forms its own group (`distinct` treats NULLs as equal). Command rows parse `'{}'` instead of their `Properties`, as `Data2` never reads them, so their `rowCount` is NULL and doesn't count.
- **Q18.** The same as Q17, per (`Format`, table). The grouping per request and `Format` keeps a group even if all its `rowCount`s are NULL, so (`Format`, table) groups with a NULL sum stay, as in the join. `array_agg` omits NULL values (Snowflake docs), so the completion groups (table NULL) don't enter the arrays, and a table name that couldn't be extracted is carried as `' '` and turned back into NULL after `flatten`. The captured name `[^ ]*` can't contain a space. `flatten` without `OUTER` omits the rows whose array is empty (Snowflake docs), so completions of requests without commands drop out, as in the inner join.
- **Q19.** Per path, the join forms all download x completion pairs; the filter `<>` removes the pairs of the same request and, since a comparison with NULL is never true, all pairs with a NULL `ClientRequestId`. A NULL path never joins. The scan therefore drops NULL requests and NULL paths, and the count is the sum over the paths of `Downloads * Completions - SameRequestPairs`. `coalesce(..., 0)` gives 0 for empty input, as `count(*)` does; `sum` would give NULL.

## Remaining differences

- Q17, Q18: the `Properties` of all completion rows of the window with a `ClientRequestId` are parsed, not only those of requests with a command. An invalid JSON document or a non-integer `rowCount` among them would make the query fail. On this data set, neither occurs: Q15 parses the `Properties` of every completion row of `IMAGINEFIRST0` in a five-day window that contains Q17's and Q18's three days, and every `rowCount` in this scope is an integer (checked on 2026-10-23, see the README of setupA.fix).
- Q19: `count(*)` returns NUMBER(18,0), the sum NUMBER(38,0); the value is the same.
- Q15: rows with the same `time_bin` are returned in no defined order, as in setupA.search.

## Associated files

Same as setupA.search -- only the query files differ.

| File | Purpose |
|---|---|
| `schema_08.sql` | VARCHAR Properties schema, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_08.sql` | Loads data with raw JSON strings in VARCHAR Properties |
| `schema_14.sql` | Zero-copy clone `simple_schema_ordered_cluster_day_level_source_hour_clone_sos` with `EQUALITY(ClientRequestId)` + `FULL_TEXT` on the seven text columns |

## Benchmark result

2026-11-10, one run, Gen1 Small (`GEN1_SMALL_DEFAULT`), server version 10.41.100, on `simple_schema_ordered_cluster_day_level_source_hour_clone_sos`, batch `2026-11-10_15-40-26` in `results/snowflake/1TB_4cores-16GB-3replicas-calibration-S_Gen1/`, with setupA.search as the same-session reference (latency = mean of iterations 11-20):

| Query | setupA.search (ms) | setupA.search.3 (ms) | Change |
|---|---:|---:|---:|
| Q15 | 954.9 | 1,015.3 | +60 ms (+6.3%) |
| Q17 | 1,057.6 | 1,000.3 | -57 ms (-5.4%) |
| Q18 | 1,032.7 | 1,255.8 | +223 ms (+21.6%) |
| Q19 | 1,462.1 | 1,262.0 | -200 ms (-13.7%) |
| Total (19 queries) | 16,873.8 | 16,909.9 | +36 ms (+0.2%) |

- No gain in total: the four rewritten queries +26 ms together, the 15 unchanged ones +10 ms (single queries up to ±48 ms).
- Q19 without the join is clearly faster; Q18 with `array_agg` + `lateral flatten` clearly slower; Q15 and Q17 within the variation.
- Every execution of every query returned the same rows as setupA.search in the same batch.
- Q17-Q19 come from a re-run (17:00-17:03, moved into the batch directory). In the first version, Q17 and Q18 used `Rows` as a column alias, which Snowflake rejects (syntax error); it is now `CompletionRows`. The failed Q17 run is in `results/snowflake/1TB_4cores-16GB-3replicas-test/2026-11-10_15-40-26/`.

See `snowflake/LABOUR_REPORT.md`, section "2026-11-10: `setupA.fix.2` and `setupA.search.3`".

Second run (2026-11-10 evening, batch `2026-11-10_17-23-07`, same table and warehouse, with setupA.search and setupA.search.4 in one session): 16,990.2 ms against 16,905.3 ms for setupA.search (+0.5%). Q15 +122 ms, Q17 -42 ms, Q18 +61 ms, Q19 -70 ms. All result rows match setupA.search.

Conclusion (user, 2026-11-10): in the best configuration, the single-pass versions don't pay off on Snowflake; Snowflake computes the CTE of these queries once (operator statistics, 2026-11-10), so a single pass can't save a read; the effect on a table without a clustering key wasn't checked. No measurable gain in total in either run; only Q19 without its join is consistently faster (-70 to -200 ms), below the run-to-run variation of the total; Q18 is slower in both runs. setupA.search remains the query set of the best configuration. See `snowflake/LABOUR_REPORT.md`, section "2026-11-10 (evening): `setupA.search`, `setupA.search.3` and `setupA.search.4` in one session".
