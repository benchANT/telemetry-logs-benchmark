# setupC.search

`setupC.tweaked` with the five KQL `has` filters expressed with Snowflake's `SEARCH` function instead of word-boundary regexes, created on 2026-10-24 for step 4 of the evaluation plan (search optimization). Same table and schema as setupC.fix: `Properties` VARIANT (JSON) with `duration`/`cpuTime`/`downloadDuration` converted to integer microseconds at ingestion time, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. The set is meant to be measured twice: on the existing table without search optimization, and on a clone with search optimization.

## Changes vs setupC.tweaked (5 queries)

Regex patterns are shown as the regex itself; in the SQL files, backslashes are doubled inside the string literals.

| Query | setupC.tweaked | setupC.search |
|---|---|---|
| Q01 | `regexp_like(Message, '.*\benabled\b.*', 'is')` | `search(Message, 'enabled')` |
| Q02 | `regexp_like(Message, '.*\bSafeArrayRankMismatch\b.*', 'is')` | `search(Message, 'safeArrayRankMismatch')` |
| Q04 | seven OR-ed regexps, one per column (`Properties::string`) | `search((Source, Node, Level, Component, ClientRequestId, Message, Properties), 'Internal')` |
| Q10 | `regexp_like(Message, '.*\bDownloaded\b.*', 'is')` | `search(Message, 'downloaded')` |
| Q13 | `regexp_like(Properties::string, '.*\bparquet\b.*', 'is')` | `search(Properties, 'parquet')` |

All other queries are byte-identical to setupC.tweaked. The search terms use the spelling of the ADX originals; `SEARCH` is case-insensitive.

## Semantics

KQL `has` is a case-insensitive whole-term match, a term being a maximal run of alphanumeric characters. `SEARCH` with the default analyzer (`DEFAULT_ANALYZER`, default search mode `OR`; every search string here is a single token) splits the text at whitespace and at the characters ``[ ] ; < > ( ) { } | ! , ' " * & ? + / : = @ . - $ % \ _`` and matches case-insensitively (Snowflake documentation). The two therefore agree except where the term touches a non-alphanumeric character that isn't a delimiter, such as `#`, `^`, `~`, the backtick or non-ASCII punctuation: KQL splits there, `SEARCH` doesn't. Unlike the `\b` regex of setupC.fix, `SEARCH` splits at `_`, as KQL presumably does.

- Q04: `SEARCH` covers the seven text columns, like setupC.fix; `Timestamp` isn't searched in either. How `SEARCH` treats a NULL in one of several columns isn't documented; the data check shows that it returns TRUE as soon as one column contains the term, and NULL when none does and at least one column is NULL. In a WHERE clause NULL acts like FALSE, so the result equals that of the OR-ed regexps.
- Q04, Q13: `Properties` is VARIANT. Per the Snowflake documentation, `SEARCH` converts VARIANT data to text for searching; whether object keys are searched as well isn't documented. setupC.fix searches `Properties::string`, which includes the keys. On this data both select the same rows (see below).

Data check of 2026-10-24, in each query's scope: `SEARCH` and an exact emulation of KQL `has` (a regex that treats every non-alphanumeric character as a separator) select the same rows for all five queries, on the setupA table and, for Q04 and Q13, on the VARIANT table of setupB (Q04: 24 rows in both, 0 missed, 0 extra; Q13: 936,943 rows). setupC's `Properties` differ from setupB's only in the three converted duration fields, which contain neither term. Still open: the comparison of the result rows of a benchmark run with setupC.fix.

## Where search optimization can help, per query

Search optimization only helps to skip micro-partitions when filtering, and under conditions in joins; expressions in the select list, aggregations, window functions and the `regexp_substr` extractions don't benefit. Filters that appear in many queries (rules from the Snowflake documentation):

- **T**: `Timestamp between ...`. Range predicates aren't among the predicate types search optimization supports (equality, `IN`, substring patterns, `SEARCH`); the cluster key (day, hour) prunes them.
- **L**: `Level = ...`. Equality is supported, but `Level` has only a few distinct values and is part of the cluster key; Snowflake recommends search optimization for columns with on the order of 100,000 distinct values or more. No practical benefit.
- **S**: `Source = ...` or `Source in (...)`. Equality on a cluster-key column that clustering already prunes; as L.

Times are the three-run averages of setupC.tweaked (identical apart from the five `SEARCH` queries).

| Query | ms (setupC.tweaked) | Other filters and operations | Column | Method | Benefit |
|---|---:|---|---|---|---|
| Q01 | 1,484 | T, L + `search(Message, 'enabled')` | Message | FULL_TEXT | unlikely: 28.6% of the `Warning` rows in the 12 h window contain the term, so the matching rows are spread over the window's partitions |
| Q02 | 4,776 | L + `search(Message, 'safeArrayRankMismatch')` | Message | FULL_TEXT | yes, probably large: no time filter, currently scans all 41 partitions with `Error` rows; only 0.2% of the `Error` rows (4,490) contain the term |
| Q03 | 519 | T + `Source ILIKE 'im%'` + `Message ILIKE '%ponse%'` | Source, Message | SUBSTRING | `Source`: no (literal shorter than 5 characters); `Message`: yes, within a 1 h window, so small |
| Q04 | 3,365 | T + `search((7 columns), 'Internal')` | all 7 text columns | FULL_TEXT on all 7 columns | yes: only 24 of 30.9 million rows in the hour contain the term |
| Q05 | 7,707 | `ClientRequestId in (8 values)` | ClientRequestId | EQUALITY | yes, the largest: no filter on a cluster-key column, 7.5-7.7 s in every setup and layout so far, high-cardinality column |
| Q06 | 343 | T, S (`in`); `case ... in ...` in the select list | -- | -- | no |
| Q07 | 231 | T, L + `startswith(Message, collate('exception', 'en-ci'))` | Message | (SUBSTRING) | no: `COLLATE` excludes it (`ILIKE` would qualify) |
| Q08 | 672 | T | -- | -- | no |
| Q09 | 1,119 | T | -- | -- | no |
| Q10 | 1,450 | T, S + `search(Message, 'downloaded')` | Message | FULL_TEXT | unlikely: 13.7% of the rows in scope contain the term |
| Q11 | 761 | T, L (subquery); T + `Node in (subquery)` | Node | (EQUALITY) | unclear: `IN` with a subquery isn't covered by the documentation, and `Node` isn't in the plan |
| Q12 | 72 | T, L; `count(distinct ...)` | -- | -- | no |
| Q13 | 876 | T, S + `Message ILIKE 'ingestioncompletionevent%'` + `search(Properties, 'parquet')` | Message, Properties | SUBSTRING, FULL_TEXT | unlikely: 25.7% of the 3.6 million completion events in the 6 h window (all sources) contain 'parquet' |
| Q14 | 290 | T + `Component = 'DOWNLOADER'` | Component | (EQUALITY) | marginal: not in the plan, 1 h window |
| Q15 | 790 | S, T + `Message ILIKE 'ingestioncompletionevent%'` | Message | SUBSTRING | possible but small: completion events are frequent |
| Q16 | 78 | T, L; `min_by`/`max_by` | -- | -- | no |
| Q17 | 828 | T, S + `ILIKE '$$ingestioncommand%'`, `ILIKE 'ingestioncompletionevent%'`; join `ClientRequestId = ClientRequestId` | Message, ClientRequestId | SUBSTRING; EQUALITY (join) | `ILIKE`: possible. Join: both sides come from the same filtered scan, a shape the documentation doesn't cover; unclear |
| Q18 | 869 | as Q17 | Message, ClientRequestId | SUBSTRING; EQUALITY (join) | as Q17 |
| Q19 | 1,259 | T, S + `ILIKE 'downloading file path:%'`, `ILIKE 'ingestioncompletionevent%'`; join on paths extracted with `regexp_substr` | Message | SUBSTRING | `ILIKE`: possible. Join: no, computed values on the probe side aren't supported |

Clear candidates are Q05 (EQUALITY) and Q02 and Q04 (FULL_TEXT): the terms of Q02 and Q04 are rare (data check of 2026-10-24), and Q02 and Q05 are the only queries without a time filter. The terms of Q01, Q10 and Q13 occur in 14-29% of the rows in scope, so a full-text index can hardly skip partitions there. The `ILIKE` filters would only benefit from `SUBSTRING(Message)` and lie in queries that clustering already narrows down. Whether a query uses the search access path is decided at run time; the query profile shows it as "Search Optimization Access".

## Search optimization (set up on a clone on 2026-10-25, see Benchmark result)

- Requires Enterprise Edition or higher.
- `SEARCH` is only accelerated by a `FULL_TEXT` search optimization that covers all searched columns, with the same analyzer as the `SEARCH` call (here the default). Enabling search optimization for the whole table doesn't cover `SEARCH`.
- `SUBSTRING` search optimization accelerates `LIKE`, `ILIKE`, `CONTAINS`, `STARTSWITH`, `REGEXP_LIKE` and similar predicates with literals of at least five characters, but not predicates that apply `COLLATE` or a function such as `lower()` to the column. In this set that excludes Q07 (`startswith(Message, collate('exception', 'en-ci'))`, taken over from setupC.fix).
- Planned methods: `EQUALITY(ClientRequestId)` for Q05's `IN` list; `FULL_TEXT(Source, Node, Level, Component, ClientRequestId, Message, Properties)` for Q01, Q02, Q04, Q10 and Q13; optionally `SUBSTRING(Message)` for the `ILIKE` filters of Q03, Q13, Q15, Q17, Q18 and Q19.
- On a zero-copy clone, so the existing table and all measurements on it stay unchanged. A clone starts with Automatic Clustering suspended (Snowflake documentation), so it keeps the layout of the original.

Cost estimate for the rebuilt setupC table `_retry` (same rows as the setupC table) (2026-10-25, `SYSTEM$ESTIMATE_SEARCH_OPTIMIZATION_COSTS`, estimated via sampling; maintenance not yet estimable, "Table is too young"): `EQUALITY(ClientRequestId)` 0.042 credits build, 0.031 GB storage; `FULL_TEXT` (seven columns) 1.094 credits, 0.348 GB; `SUBSTRING(Message)` 6.632 credits, 5.182 GB. The estimate ran, so the account is on Enterprise Edition. See `snowflake/LABOUR_REPORT.md`, section "2026-10-25: Search optimization cost estimates".

Draft (clone name to be decided):

```sql
-- cost estimate (also fails if the account isn't Enterprise Edition); needs a running warehouse
select system$estimate_search_optimization_costs('variant_schema_time_opt_ordered_cluster_day_level_source_hour.public.logs_c',
                                                 'EQUALITY(ClientRequestId)');

create database <clone_db> clone variant_schema_time_opt_ordered_cluster_day_level_source_hour;

alter table <clone_db>.public.logs_c add search optimization on
  equality(ClientRequestId),
  full_text(Source, Node, Level, Component, ClientRequestId, Message, Properties);
  -- optionally also: substring(Message)

-- before measuring: search_optimization_progress must be 100
show tables like 'LOGS_C' in database <clone_db>;
describe search optimization on <clone_db>.public.logs_c;
```

## Associated files

Same as setupC.fix -- the `.search` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_11.sql` | VARIANT Properties schema, same cluster key as schema_10, database `variant_schema_time_opt_ordered_cluster_day_level_source_hour` |
| `ingest_11.sql` | `TRY_PARSE_JSON` + in-place time string to INT microseconds conversion using `OBJECT_INSERT` with `update_flag=true` and `COALESCE` fallback |

## Benchmark result

Without search optimization, Case 26 (2026-10-24, one run, `2026-10-24_21-20-27`; latency = mean of iterations 11-20 of 20): 24,779.9 ms total, -2,706.4 ms (-9.8%) vs setupC.tweaked (three-run average, 27,486.3 ms). The five `SEARCH` queries: Q01 1,484.0 -> 1,434.4 ms (-3.3%); Q02 4,775.5 -> 2,354.2 ms (-50.7%); Q04 3,364.8 -> 3,534.0 ms (+5.0%); Q10 1,449.6 -> 1,166.1 ms (-19.6%); Q13 875.9 -> 851.6 ms (-2.8%). The 14 unchanged queries differ by -97.0 ms in sum (run-to-run variation). All result rows match setupC.fix, apart from the known Q10 tie. Per-query values and analysis: `snowflake/LABOUR_REPORT.md`, section "2026-10-24: Benchmark of the `.search` sets without search optimization".

Run 2 (2026-10-25, `2026-10-25_11-48-45`, server version 10.38.102): 24,893.6 ms total; mean of both runs 24,836.8 ms (-9.6% vs setupC.tweaked). Q02 with `SEARCH` was slower than in run 1 on all three tables (same partitions); mean of both runs 2,474.8 ms (-48.2% vs .tweaked). See `snowflake/LABOUR_REPORT.md`, section "2026-10-25: Repeat runs".

On the rebuilt table `_retry` (2026-10-25, `2026-10-25_16-22-41` and `2026-10-25_16-53-31`): 27,435.3 and 27,501.6 ms total, both in an afternoon session that was about 10% slower than earlier runs, so the totals aren't comparable with the runs above; Q02 1,587.2 and 1,559.3 ms (30 partitions). All result rows match the runs on the old table.

With search optimization (2026-10-25, zero-copy clone of the rebuilt table `_retry` `variant_schema_time_opt_ordered_cluster_day_level_source_hour_retry_clone_sos`, `schema_18.sql`: `EQUALITY(ClientRequestId)` + `FULL_TEXT` on the seven columns; build 0.845 credits): 17,173.0 ms against 28,183.4 ms on the reference clone without search optimization (`schema_17.sql`) in the same batch (`2026-10-25_21-39-54`, -39.1%). Q05 9,767.2 -> 224.0 ms (31 instead of 5,704 partitions), Q04 3,636.3 -> 1,808.6 ms (195 instead of 486 partitions); Q01, Q02, Q10 and Q13 slower (little or no pruning). The run is from the environment after the Enterprise upgrade, which is about 10% slower than earlier runs. See `snowflake/LABOUR_REPORT.md`, section "2026-10-25 (night): setupB and setupC with search optimization".

Repeat run with search optimization (2026-10-26, `2026-10-26_13-10-15`, server version 10.38.102, reference clone directly before): 17,919.9 ms against 27,937.7 ms on the reference clone (-35.9%; first run -39.1%). Q05 9,824.9 -> 213.9 ms, Q04 3,680.4 -> 1,947.0 ms. All result rows match the first run. See `snowflake/LABOUR_REPORT.md`, section "2026-10-26 (afternoon): repeat runs with search optimization".
