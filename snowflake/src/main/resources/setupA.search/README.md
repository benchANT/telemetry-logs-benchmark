# setupA.search

`setupA.tweaked` with the five KQL `has` filters expressed with Snowflake's `SEARCH` function instead of word-boundary regexes, created on 2026-10-24 for step 4 of the evaluation plan (search optimization). Same table and schema as setupA.fix: `Properties` VARCHAR + query-time `PARSE_JSON`, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. The set is meant to be measured twice: on the existing table without search optimization, and on a clone with search optimization.

## Changes vs setupA.tweaked (5 queries)

Regex patterns are shown as the regex itself; in the SQL files, backslashes are doubled inside the string literals.

| Query | setupA.tweaked | setupA.search |
|---|---|---|
| Q01 | `regexp_like(Message, '.*\benabled\b.*', 'is')` | `search(Message, 'enabled')` |
| Q02 | `regexp_like(Message, '.*\bSafeArrayRankMismatch\b.*', 'is')` | `search(Message, 'safeArrayRankMismatch')` |
| Q04 | seven OR-ed regexps, one per column | `search((Source, Node, Level, Component, ClientRequestId, Message, Properties), 'Internal')` |
| Q10 | `regexp_like(Message, '.*\bDownloaded\b.*', 'is')` | `search(Message, 'downloaded')` |
| Q13 | `regexp_like(Properties, '.*\bparquet\b.*', 'is')` | `search(Properties, 'parquet')` |

All other queries are byte-identical to setupA.tweaked. The search terms use the spelling of the ADX originals; `SEARCH` is case-insensitive.

## Semantics

KQL `has` is a case-insensitive whole-term match, a term being a maximal run of alphanumeric characters. `SEARCH` with the default analyzer (`DEFAULT_ANALYZER`, default search mode `OR`; every search string here is a single token) splits the text at whitespace and at the characters ``[ ] ; < > ( ) { } | ! , ' " * & ? + / : = @ . - $ % \ _`` and matches case-insensitively (Snowflake documentation). The two therefore agree except where the term touches a non-alphanumeric character that isn't a delimiter, such as `#`, `^`, `~`, the backtick or non-ASCII punctuation: KQL splits there, `SEARCH` doesn't. Unlike the `\b` regex of setupA.fix, `SEARCH` splits at `_`, as KQL presumably does.

- Q04: `SEARCH` covers the seven text columns, like setupA.fix; `Timestamp` isn't searched in either. How `SEARCH` treats a NULL in one of several columns isn't documented; the data check shows that it returns TRUE as soon as one column contains the term, and NULL when none does and at least one column is NULL. In a WHERE clause NULL acts like FALSE, so the result equals that of the OR-ed regexps.
- Q13: `Properties` is VARCHAR here, so `SEARCH` sees the same JSON text as the regex of setupA.fix.

Data check of 2026-10-24 on the setupA table, in each query's scope: `SEARCH` and an exact emulation of KQL `has` (a regex that treats every non-alphanumeric character as a separator) select the same rows for all five queries (Q04: 24 rows in both, 0 missed, 0 extra; Q13: 936,943 rows). Still open: the comparison of the result rows of a benchmark run with setupA.fix.

## Where search optimization can help, per query

Search optimization only helps to skip micro-partitions when filtering, and under conditions in joins; expressions in the select list, aggregations, window functions and the `regexp_substr` extractions don't benefit. Filters that appear in many queries (rules from the Snowflake documentation):

- **T**: `Timestamp between ...`. Range predicates aren't among the predicate types search optimization supports (equality, `IN`, substring patterns, `SEARCH`); the cluster key (day, hour) prunes them.
- **L**: `Level = ...`. Equality is supported, but `Level` has only a few distinct values and is part of the cluster key; Snowflake recommends search optimization for columns with on the order of 100,000 distinct values or more. No practical benefit.
- **S**: `Source = ...` or `Source in (...)`. Equality on a cluster-key column that clustering already prunes; as L.

Times are the three-run averages of setupA.tweaked (identical apart from the five `SEARCH` queries).

| Query | ms (setupA.tweaked) | Other filters and operations | Column | Method | Benefit |
|---|---:|---|---|---|---|
| Q01 | 1,491 | T, L + `search(Message, 'enabled')` | Message | FULL_TEXT | unlikely: 28.6% of the `Warning` rows in the 12 h window contain the term, so the matching rows are spread over the window's partitions |
| Q02 | 4,037 | L + `search(Message, 'safeArrayRankMismatch')` | Message | FULL_TEXT | yes, probably large: no time filter, currently scans all 38 partitions with `Error` rows; only 0.2% of the `Error` rows (4,490) contain the term |
| Q03 | 504 | T + `Source ILIKE 'im%'` + `Message ILIKE '%ponse%'` | Source, Message | SUBSTRING | `Source`: no (literal shorter than 5 characters); `Message`: yes, within a 1 h window, so small |
| Q04 | 2,995 | T + `search((7 columns), 'Internal')` | all 7 text columns | FULL_TEXT on all 7 columns | yes: only 24 of 30.9 million rows in the hour contain the term |
| Q05 | 7,549 | `ClientRequestId in (8 values)` | ClientRequestId | EQUALITY | yes, the largest: no filter on a cluster-key column, 7.5-7.7 s in every setup and layout so far, high-cardinality column |
| Q06 | 335 | T, S (`in`); `case ... in ...` in the select list | -- | -- | no |
| Q07 | 236 | T, L + `startswith(Message, collate('exception', 'en-ci'))` | Message | (SUBSTRING) | no: `COLLATE` excludes it (`ILIKE` would qualify) |
| Q08 | 707 | T | -- | -- | no |
| Q09 | 1,134 | T | -- | -- | no |
| Q10 | 1,421 | T, S + `search(Message, 'downloaded')` | Message | FULL_TEXT | unlikely: 13.7% of the rows in scope contain the term |
| Q11 | 758 | T, L (subquery); T + `Node in (subquery)` | Node | (EQUALITY) | unclear: `IN` with a subquery isn't covered by the documentation, and `Node` isn't in the plan |
| Q12 | 91 | T, L; `count(distinct ...)` | -- | -- | no |
| Q13 | 806 | T, S + `Message ILIKE 'ingestioncompletionevent%'` + `search(Properties, 'parquet')` | Message, Properties | SUBSTRING, FULL_TEXT | unlikely: 25.7% of the 3.6 million completion events in the 6 h window (all sources) contain 'parquet' |
| Q14 | 402 | T + `Component = 'DOWNLOADER'` | Component | (EQUALITY) | marginal: not in the plan, 1 h window |
| Q15 | 833 | S, T + `Message ILIKE 'ingestioncompletionevent%'` | Message | SUBSTRING | possible but small: completion events are frequent |
| Q16 | 70 | T, L; `min_by`/`max_by` | -- | -- | no |
| Q17 | 853 | T, S + `ILIKE '$$ingestioncommand%'`, `ILIKE 'ingestioncompletionevent%'`; join `ClientRequestId = ClientRequestId` | Message, ClientRequestId | SUBSTRING; EQUALITY (join) | `ILIKE`: possible. Join: both sides come from the same filtered scan, a shape the documentation doesn't cover; unclear |
| Q18 | 878 | as Q17 | Message, ClientRequestId | SUBSTRING; EQUALITY (join) | as Q17 |
| Q19 | 1,196 | T, S + `ILIKE 'downloading file path:%'`, `ILIKE 'ingestioncompletionevent%'`; join on paths extracted with `regexp_substr` | Message | SUBSTRING | `ILIKE`: possible. Join: no, computed values on the probe side aren't supported |

Clear candidates are Q05 (EQUALITY) and Q02 and Q04 (FULL_TEXT): the terms of Q02 and Q04 are rare (data check of 2026-10-24), and Q02 and Q05 are the only queries without a time filter. The terms of Q01, Q10 and Q13 occur in 14-29% of the rows in scope, so a full-text index can hardly skip partitions there. The `ILIKE` filters would only benefit from `SUBSTRING(Message)` and lie in queries that clustering already narrows down. Whether a query uses the search access path is decided at run time; the query profile shows it as "Search Optimization Access".

## Search optimization (set up on a clone on 2026-10-25, see Benchmark result)

- Requires Enterprise Edition or higher.
- `SEARCH` is only accelerated by a `FULL_TEXT` search optimization that covers all searched columns, with the same analyzer as the `SEARCH` call (here the default). Enabling search optimization for the whole table doesn't cover `SEARCH`.
- `SUBSTRING` search optimization accelerates `LIKE`, `ILIKE`, `CONTAINS`, `STARTSWITH`, `REGEXP_LIKE` and similar predicates with literals of at least five characters, but not predicates that apply `COLLATE` or a function such as `lower()` to the column. In this set that excludes Q07 (`startswith(Message, collate('exception', 'en-ci'))`, taken over from setupA.fix).
- Planned methods: `EQUALITY(ClientRequestId)` for Q05's `IN` list; `FULL_TEXT(Source, Node, Level, Component, ClientRequestId, Message, Properties)` for Q01, Q02, Q04, Q10 and Q13; optionally `SUBSTRING(Message)` for the `ILIKE` filters of Q03, Q13, Q15, Q17, Q18 and Q19.
- On a zero-copy clone, so the existing table and all measurements on it stay unchanged. A clone starts with Automatic Clustering suspended (Snowflake documentation), so it keeps the layout of the original.

Cost estimate for this table (2026-10-25, `SYSTEM$ESTIMATE_SEARCH_OPTIMIZATION_COSTS`, estimated via sampling; maintenance not yet estimable, "Table is too young"): `EQUALITY(ClientRequestId)` 0.041 credits build, 0.030 GB storage; `FULL_TEXT` (seven columns) 1.141 credits, 0.368 GB; `SUBSTRING(Message)` 11.985 credits, 4.925 GB. The estimate ran, so the account is on Enterprise Edition. See `snowflake/LABOUR_REPORT.md`, section "2026-10-25: Search optimization cost estimates".

Draft (clone name to be decided):

```sql
-- cost estimate (also fails if the account isn't Enterprise Edition); needs a running warehouse
select system$estimate_search_optimization_costs('simple_schema_ordered_cluster_day_level_source_hour.public.logs_c',
                                                 'EQUALITY(ClientRequestId)');

create database <clone_db> clone simple_schema_ordered_cluster_day_level_source_hour;

alter table <clone_db>.public.logs_c add search optimization on
  equality(ClientRequestId),
  full_text(Source, Node, Level, Component, ClientRequestId, Message, Properties);
  -- optionally also: substring(Message)

-- before measuring: search_optimization_progress must be 100
show tables like 'LOGS_C' in database <clone_db>;
describe search optimization on <clone_db>.public.logs_c;
```

## Associated files

Same as setupA.fix -- the `.search` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_08.sql` | VARCHAR Properties schema, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_08.sql` | Loads data with raw JSON strings in VARCHAR Properties |

## Benchmark result

Without search optimization, Case 24 (2026-10-24, one run, `2026-10-24_21-20-27`; latency = mean of iterations 11-20 of 20): 24,671.2 ms total, -1,625.3 ms (-6.2%) vs setupA.tweaked (three-run average, 26,296.5 ms). The five `SEARCH` queries: Q01 1,491.2 -> 1,459.1 ms (-2.2%); Q02 4,037.2 -> 2,147.3 ms (-46.8%); Q04 2,995.0 -> 3,277.9 ms (+9.4%); Q10 1,420.9 -> 1,239.6 ms (-12.8%); Q13 806.4 -> 812.2 ms (+0.7%). The 14 unchanged queries differ by +189.3 ms in sum (run-to-run variation). All result rows match setupA.fix, apart from the known Q10 tie. Per-query values and analysis: `snowflake/LABOUR_REPORT.md`, section "2026-10-24: Benchmark of the `.search` sets without search optimization".

Run 2 (2026-10-25, `2026-10-25_11-48-45`, server version 10.38.102): 24,324.6 ms total; mean of both runs 24,497.9 ms (-6.8% vs setupA.tweaked). Q02 with `SEARCH` was slower than in run 1 on all three tables (same partitions); mean of both runs 2,226.9 ms (-44.8% vs .tweaked). See `snowflake/LABOUR_REPORT.md`, section "2026-10-25: Repeat runs".

With search optimization (2026-10-25, zero-copy clone `simple_schema_ordered_cluster_day_level_source_hour_clone_sos`, `schema_14.sql`: `EQUALITY(ClientRequestId)` + `FULL_TEXT` on the seven columns; build 0.803 credits): 16,523.4 ms against 26,949.7 ms on the reference clone without search optimization in the same session (-38.7%). Q05 9,688.9 -> 293.9 ms (31 instead of 5,572 partitions), Q04 3,125.8 -> 1,478.6 ms (183 instead of 453 partitions); Q02 unchanged; Q01, Q10 and Q13 8-11% slower (frequent terms, little or no pruning). The afternoon session was about 10% slower than earlier runs, so the absolute values aren't comparable with them. See `snowflake/LABOUR_REPORT.md`, section "2026-10-25: setupA with search optimization".

Second measurement with search optimization (2026-10-25 evening, `2026-10-25_19-23-50`): 16,486.2 ms against 26,997.3 ms on the reference clone (-38.9%); the original table took 27,217.3 ms in the same session. See section "2026-10-25 (evening)".

Third measurement on `_clone_sos` (2026-10-26, `2026-10-26_13-10-15`, server version 10.38.102, without a reference run): 17,019.5 ms (+3.2% against the second); Q05 226.8 ms, Q04 1,551.9 ms. In the same session, `setupA.search.2` took 17,002.3 ms. All result rows match the earlier runs. See `snowflake/LABOUR_REPORT.md`, section "2026-10-26 (afternoon): repeat runs with search optimization".

On the table without a clustering key, with search optimization (2026-11-09; zero-copy clones of `simple_schema`; Enterprise Edition, server version 10.40.103; one run per warehouse: Gen1 Small = `GEN1_SMALL_DEFAULT`, batch `2026-11-09_18-00-20`; Gen2 X-Small = `GEN2_XSMALL`, batch `2026-11-09_21-16-40` in `results/snowflake/1TB-XS_Gen2/`):

| Table | Search optimization | Gen1 Small (ms) | Gen2 X-Small (ms) |
|---|---|---:|---:|
| `simple_schema_clone_sos` | `schema_20.sql`: `EQUALITY(ClientRequestId)` + `FULL_TEXT` on the seven columns; build 0.799 credits | 40,021.3 | 52,919.8 |
| `simple_schema_clone_sos_source` | `schema_21.sql`: as above, plus `EQUALITY(Source)`; build 0.835 credits | 40,075.2 | 53,473.0 |
| `simple_schema_ordered_cluster_day_level_source_hour_clone_sos` (best configuration, fourth measurement) | `schema_14.sql` | 17,123.2 | 17,892.6 |

`setupA.fix` on `simple_schema` without search optimization took 147,957.9 ms (Gen1 Small) and 159,949.7 ms (Gen2 X-Small) in the same batches, so `_clone_sos` is 73% and 67% faster; the comparison includes the switch from `.fix` to `.search`. On Gen1 Small: Q05 8,935.5 -> 264.0 ms (14 instead of 5,183 partitions); Q02 36,053.8 -> 18,840.4 ms (2,953 partitions); the source queries Q06, Q10, Q15 and Q17-Q19 read 86% to 94% fewer bytes. The `Source IN (...)` filters are pruned although `_clone_sos` has no `EQUALITY` access path on `Source`: Q06's profile shows `Search Optimization Access` (323 of 5,183 partitions), and the only access path on `Source` is `FULL_TEXT`; the Snowflake documentation doesn't describe this. `EQUALITY(Source)` adds nothing: same partitions in every query, totals +0.1% (Gen1 Small) and +1.0% (Gen2 X-Small). The best configuration is 0.6% to 3.9% slower than in the three earlier measurements. All result rows match the earlier runs. See `snowflake/LABOUR_REPORT.md`, section "2026-11-09: vanilla, vanilla with search optimization and the best configuration on Gen1 Small and Gen2 X-Small".
