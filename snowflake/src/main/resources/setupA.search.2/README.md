# setupA.search.2

`setupA.search` with Q01 and Q13 back on the word-boundary regexes of `setupA.tweaked`, created on 2026-10-25 for tables with search optimization (step 4 of the evaluation plan). `SEARCH` stays in Q02, Q04 and Q10. Same table and schema as setupA.search: `Properties` VARCHAR + query-time `PARSE_JSON`, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. Intended for the search-optimized clone `simple_schema_ordered_cluster_day_level_source_hour_clone_sos` (`schema_14.sql`: `EQUALITY(ClientRequestId)` + `FULL_TEXT` on the seven text columns).

## Changes vs setupA.search (2 queries)

Regex patterns are shown as the regex itself; in the SQL files, backslashes are doubled inside the string literals.

| Query | setupA.search | setupA.search.2 (= setupA.tweaked) |
|---|---|---|
| Q01 | `search(Message, 'enabled')` | `regexp_like(Message, '.*enabled.*', 'is')` |
| Q13 | `search(Properties, 'parquet')` | `regexp_like(Properties, '.*parquet.*', 'is')` |

All other queries are byte-identical to setupA.search; Q01 and Q13 are byte-identical to setupA.tweaked.

## Why these two

Measured on 2026-10-25 within one session, `setupA.search` on the reference clone without search optimization (`_clone`) and on the search-optimized clone (`_clone_sos`); ms, mean of iterations 11-20 (see `snowflake/LABOUR_REPORT.md`, section "2026-10-25: setupA with search optimization"). The percentages in parentheses in the last column compare `SEARCH` with the `.tweaked` regex without search optimization (`.search` runs of 2026-10-24 and 2026-10-25 against the three-run mean of setupA.tweaked).

| Query | `SEARCH`, `_clone` | `SEARCH`, `_clone_sos` | Partitions | Choice in setupA.search.2 |
|---|---:|---:|---|---|
| Q01 | 1,448.7 | 1,561.6 (+7.8%) | 74 → 74 | regex (from setupA.tweaked): the access path skips no partition and adds overhead; without search optimization `SEARCH` was only slightly faster than the regex (-2.2% / -3.7%) |
| Q02 | 2,085.0 | 2,087.1 (+0.1%) | 38 → 38 | `SEARCH`: no overhead, and without search optimization `SEARCH` was much faster than the regex (-46.8% / -42.9%) |
| Q04 | 3,125.8 | 1,478.6 (-52.7%) | 453 → 183 | `SEARCH`: only `SEARCH` can use the full-text access path, which halves Q04 |
| Q10 | 1,150.2 | 1,256.9 (+9.3%) | 68 → 62 | `SEARCH`: overhead, but without search optimization `SEARCH` was clearly faster than the regex (-12.8% / -25.1%), so it should stay ahead (to be measured) |
| Q13 | 875.1 | 967.7 (+10.6%) | 153 → 119 | regex (from setupA.tweaked): overhead larger than the savings; without search optimization `SEARCH` and the regex were on par (+0.7% / +1.8%) |

Per the Snowflake documentation, the `FULL_TEXT` access path only serves `SEARCH`; regex predicates could only use a `SUBSTRING` access path, which isn't set up (decision of 2026-10-25). The regexes of Q01 and Q13 therefore shouldn't pay the lookup overhead. Whether setupA.search.2 is faster than setupA.search on the search-optimized table is open until both run in the same session.

## Semantics

Same as setupA.search, apart from Q01 and Q13, which use the word-boundary regex of setupA.fix/setupA.tweaked again. In general the two forms differ where the term touches `_` (the `` regex treats `_` as part of a word, `SEARCH` and KQL `has` split there; see the setupA.search README). On this data they select the same rows: data check of 2026-10-24, and identical result rows in all `.tweaked` and `.search` runs.

## Measurement plan

Run setupA.search and setupA.search.2 on the search-optimized clone in the same batch, so both see the same session:

```bash
DBS="setupA.search-simple_schema_ordered_cluster_day_level_source_hour_clone_sos setupA.search.2-simple_schema_ordered_cluster_day_level_source_hour_clone_sos"
```

## Associated files

Same as setupA.search -- the `.search.2` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_08.sql` | VARCHAR Properties schema, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_08.sql` | Loads data with raw JSON strings in VARCHAR Properties |
| `schema_13.sql` | zero-copy clone of the setupA table without search optimization (reference) |
| `schema_14.sql` | zero-copy clone of the setupA table with `EQUALITY(ClientRequestId)` + `FULL_TEXT` (target table of this set) |

## Benchmark result

On `_clone_sos` (2026-10-25, `2026-10-25_20-38-33`, server version 10.38.102): 16,669.5 ms total, against 16,486.2 ms for setupA.search on the same table (`2026-10-25_19-23-50`, mostly 10.38.101): +183.3 ms. The regex versions are slower: Q01 1,629.2 vs 1,589.6 ms, Q13 1,013.8 vs 897.1 ms. Part of the difference may come from the different server versions, but there is no gain; setupA.search stays the set for the search-optimized table. All result rows match setupA.search. See `snowflake/LABOUR_REPORT.md`, section "2026-10-25 (evening)".

Same-session comparison (2026-10-26, `2026-10-26_13-10-15`, both on 10.38.102, setupA.search directly before): 17,002.3 ms against 17,019.5 ms for setupA.search (-17.2 ms, a tie). The regex is faster in Q01 (1,628.6 vs 1,684.2 ms) and slower in Q13 (1,042.0 vs 937.1 ms). The conclusion stands: no gain. See `snowflake/LABOUR_REPORT.md`, section "2026-10-26 (afternoon): repeat runs with search optimization".
