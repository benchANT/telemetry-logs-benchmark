# setupB.search

`setupB.tweaked` with the five KQL `has` filters expressed with Snowflake's `SEARCH` function instead of word-boundary regexes, created on 2026-10-24 for step 4 of the evaluation plan (search optimization). Same table and schema as setupB.fix: `Properties` VARIANT (JSON), time fields parsed at query time, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. The set is meant to be measured twice: on the existing table without search optimization, and on a clone with search optimization.

## Changes vs setupB.tweaked (5 queries)

Regex patterns are shown as the regex itself; in the SQL files, backslashes are doubled inside the string literals.

| Query | setupB.tweaked | setupB.search |
|---|---|---|
| Q01 | `regexp_like(Message, '.*\benabled\b.*', 'is')` | `search(Message, 'enabled')` |
| Q02 | `regexp_like(Message, '.*\bSafeArrayRankMismatch\b.*', 'is')` | `search(Message, 'safeArrayRankMismatch')` |
| Q04 | seven OR-ed regexps, one per column (`Properties::string`) | `search((Source, Node, Level, Component, ClientRequestId, Message, Properties), 'Internal')` |
| Q10 | `regexp_like(Message, '.*\bDownloaded\b.*', 'is')` | `search(Message, 'downloaded')` |
| Q13 | `regexp_like(Properties::string, '.*\bparquet\b.*', 'is')` | `search(Properties, 'parquet')` |

All other queries are byte-identical to setupB.tweaked. The search terms use the spelling of the ADX originals; `SEARCH` is case-insensitive.

## Semantics

KQL `has` is a case-insensitive whole-term match, a term being a maximal run of alphanumeric characters. `SEARCH` with the default analyzer (`DEFAULT_ANALYZER`, default search mode `OR`; every search string here is a single token) splits the text at whitespace and at the characters ``[ ] ; < > ( ) { } | ! , ' " * & ? + / : = @ . - $ % \ _`` and matches case-insensitively (Snowflake documentation). The two therefore agree except where the term touches a non-alphanumeric character that isn't a delimiter, such as `#`, `^`, `~`, the backtick or non-ASCII punctuation: KQL splits there, `SEARCH` doesn't. Unlike the `\b` regex of setupB.fix, `SEARCH` splits at `_`, as KQL presumably does.

- Q04: `SEARCH` covers the seven text columns, like setupB.fix; `Timestamp` isn't searched in either. How `SEARCH` treats a NULL in one of several columns isn't documented; the data check shows that it returns TRUE as soon as one column contains the term, and NULL when none does and at least one column is NULL. In a WHERE clause NULL acts like FALSE, so the result equals that of the OR-ed regexps.
- Q04, Q13: `Properties` is VARIANT. Per the Snowflake documentation, `SEARCH` converts VARIANT data to text for searching; whether object keys are searched as well isn't documented. setupB.fix searches `Properties::string`, which includes the keys. On this data both select the same rows (see below).

Data check of 2026-10-24, in each query's scope: `SEARCH` and an exact emulation of KQL `has` (a regex that treats every non-alphanumeric character as a separator) select the same rows for all five queries, on the setupA table and, for Q04 and Q13, on this VARIANT table (Q04: 24 rows in both, 0 missed, 0 extra; Q13: 936,943 rows). Still open: the comparison of the result rows of a benchmark run with setupB.fix.

## Where search optimization can help, per query

Search optimization only helps to skip micro-partitions when filtering, and under conditions in joins; expressions in the select list, aggregations, window functions and the `regexp_substr` extractions don't benefit. Filters that appear in many queries (rules from the Snowflake documentation):

- **T**: `Timestamp between ...`. Range predicates aren't among the predicate types search optimization supports (equality, `IN`, substring patterns, `SEARCH`); the cluster key (day, hour) prunes them.
- **L**: `Level = ...`. Equality is supported, but `Level` has only a few distinct values and is part of the cluster key; Snowflake recommends search optimization for columns with on the order of 100,000 distinct values or more. No practical benefit.
- **S**: `Source = ...` or `Source in (...)`. Equality on a cluster-key column that clustering already prunes; as L.

Times are the three-run averages of setupB.tweaked (identical apart from the five `SEARCH` queries).

| Query | ms (setupB.tweaked) | Other filters and operations | Column | Method | Benefit |
|---|---:|---|---|---|---|
| Q01 | 1,474 | T, L + `search(Message, 'enabled')` | Message | FULL_TEXT | unlikely: 28.6% of the `Warning` rows in the 12 h window contain the term, so the matching rows are spread over the window's partitions |
| Q02 | 3,678 | L + `search(Message, 'safeArrayRankMismatch')` | Message | FULL_TEXT | yes, probably large: no time filter, currently scans all 36 partitions with `Error` rows; only 0.2% of the `Error` rows (4,490) contain the term |
| Q03 | 541 | T + `Source ILIKE 'im%'` + `Message ILIKE '%ponse%'` | Source, Message | SUBSTRING | `Source`: no (literal shorter than 5 characters); `Message`: yes, within a 1 h window, so small |
| Q04 | 3,377 | T + `search((7 columns), 'Internal')` | all 7 text columns | FULL_TEXT on all 7 columns | yes: only 24 of 30.9 million rows in the hour contain the term |
| Q05 | 7,615 | `ClientRequestId in (8 values)` | ClientRequestId | EQUALITY | yes, the largest: no filter on a cluster-key column, 7.5-7.7 s in every setup and layout so far, high-cardinality column |
| Q06 | 365 | T, S (`in`); `case ... in ...` in the select list | -- | -- | no |
| Q07 | 208 | T, L + `startswith(Message, collate('exception', 'en-ci'))` | Message | (SUBSTRING) | no: `COLLATE` excludes it (`ILIKE` would qualify) |
| Q08 | 685 | T | -- | -- | no |
| Q09 | 1,144 | T | -- | -- | no |
| Q10 | 1,444 | T, S + `search(Message, 'downloaded')` | Message | FULL_TEXT | unlikely: 13.7% of the rows in scope contain the term |
| Q11 | 759 | T, L (subquery); T + `Node in (subquery)` | Node | (EQUALITY) | unclear: `IN` with a subquery isn't covered by the documentation, and `Node` isn't in the plan |
| Q12 | 77 | T, L; `count(distinct ...)` | -- | -- | no |
| Q13 | 926 | T, S + `Message ILIKE 'ingestioncompletionevent%'` + `search(Properties, 'parquet')` | Message, Properties | SUBSTRING, FULL_TEXT | unlikely: 25.7% of the 3.6 million completion events in the 6 h window (all sources) contain 'parquet' |
| Q14 | 324 | T + `Component = 'DOWNLOADER'` | Component | (EQUALITY) | marginal: not in the plan, 1 h window |
| Q15 | 781 | S, T + `Message ILIKE 'ingestioncompletionevent%'` | Message | SUBSTRING | possible but small: completion events are frequent |
| Q16 | 73 | T, L; `min_by`/`max_by` | -- | -- | no |
| Q17 | 814 | T, S + `ILIKE '$$ingestioncommand%'`, `ILIKE 'ingestioncompletionevent%'`; join `ClientRequestId = ClientRequestId` | Message, ClientRequestId | SUBSTRING; EQUALITY (join) | `ILIKE`: possible. Join: both sides come from the same filtered scan, a shape the documentation doesn't cover; unclear |
| Q18 | 821 | as Q17 | Message, ClientRequestId | SUBSTRING; EQUALITY (join) | as Q17 |
| Q19 | 1,177 | T, S + `ILIKE 'downloading file path:%'`, `ILIKE 'ingestioncompletionevent%'`; join on paths extracted with `regexp_substr` | Message | SUBSTRING | `ILIKE`: possible. Join: no, computed values on the probe side aren't supported |

Clear candidates are Q05 (EQUALITY) and Q02 and Q04 (FULL_TEXT): the terms of Q02 and Q04 are rare (data check of 2026-10-24), and Q02 and Q05 are the only queries without a time filter. The terms of Q01, Q10 and Q13 occur in 14-29% of the rows in scope, so a full-text index can hardly skip partitions there. The `ILIKE` filters would only benefit from `SUBSTRING(Message)` and lie in queries that clustering already narrows down. Whether a query uses the search access path is decided at run time; the query profile shows it as "Search Optimization Access".

## Search optimization (set up on a clone on 2026-10-25, see Benchmark result)

- Requires Enterprise Edition or higher.
- `SEARCH` is only accelerated by a `FULL_TEXT` search optimization that covers all searched columns, with the same analyzer as the `SEARCH` call (here the default). Enabling search optimization for the whole table doesn't cover `SEARCH`.
- `SUBSTRING` search optimization accelerates `LIKE`, `ILIKE`, `CONTAINS`, `STARTSWITH`, `REGEXP_LIKE` and similar predicates with literals of at least five characters, but not predicates that apply `COLLATE` or a function such as `lower()` to the column. In this set that excludes Q07 (`startswith(Message, collate('exception', 'en-ci'))`, taken over from setupB.fix).
- Planned methods: `EQUALITY(ClientRequestId)` for Q05's `IN` list; `FULL_TEXT(Source, Node, Level, Component, ClientRequestId, Message, Properties)` for Q01, Q02, Q04, Q10 and Q13; optionally `SUBSTRING(Message)` for the `ILIKE` filters of Q03, Q13, Q15, Q17, Q18 and Q19.
- On a zero-copy clone, so the existing table and all measurements on it stay unchanged. A clone starts with Automatic Clustering suspended (Snowflake documentation), so it keeps the layout of the original.

Cost estimate for this table (2026-10-25, `SYSTEM$ESTIMATE_SEARCH_OPTIMIZATION_COSTS`, estimated via sampling; maintenance not yet estimable, "Table is too young"): `EQUALITY(ClientRequestId)` 0.043 credits build, 0.032 GB storage; `FULL_TEXT` (seven columns) 1.115 credits, 0.372 GB; `SUBSTRING(Message)` 6.765 credits, 4.953 GB. The estimate ran, so the account is on Enterprise Edition. See `snowflake/LABOUR_REPORT.md`, section "2026-10-25: Search optimization cost estimates".

Draft (clone name to be decided):

```sql
-- cost estimate (also fails if the account isn't Enterprise Edition); needs a running warehouse
select system$estimate_search_optimization_costs('variant_schema_ordered_cluster_day_level_source_hour.public.logs_c',
                                                 'EQUALITY(ClientRequestId)');

create database <clone_db> clone variant_schema_ordered_cluster_day_level_source_hour;

alter table <clone_db>.public.logs_c add search optimization on
  equality(ClientRequestId),
  full_text(Source, Node, Level, Component, ClientRequestId, Message, Properties);
  -- optionally also: substring(Message)

-- before measuring: search_optimization_progress must be 100
show tables like 'LOGS_C' in database <clone_db>;
describe search optimization on <clone_db>.public.logs_c;
```

## Associated files

Same as setupB.fix -- the `.search` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_10.sql` | VARIANT Properties schema, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_10.sql` | Loads data with `TRY_PARSE_JSON(properties)` -- no field conversion |

## Benchmark result

Without search optimization, Case 25 (2026-10-24, one run, `2026-10-24_21-20-27`; latency = mean of iterations 11-20 of 20): 24,332.5 ms total, -1,947.6 ms (-7.4%) vs setupB.tweaked (three-run average, 26,280.1 ms). The five `SEARCH` queries: Q01 1,473.5 -> 1,445.7 ms (-1.9%); Q02 3,678.1 -> 1,855.1 ms (-49.6%); Q04 3,376.5 -> 3,649.0 ms (+8.1%); Q10 1,444.3 -> 1,128.9 ms (-21.8%); Q13 926.4 -> 956.5 ms (+3.2%). The 14 unchanged queries differ by -83.9 ms in sum (run-to-run variation). All result rows match setupB.fix, apart from the known Q10 tie. Per-query values and analysis: `snowflake/LABOUR_REPORT.md`, section "2026-10-24: Benchmark of the `.search` sets without search optimization".

Run 2 (2026-10-25, `2026-10-25_11-48-45`, server version 10.38.102): 24,880.6 ms total; mean of both runs 24,606.6 ms (-6.4% vs setupB.tweaked). Q02 with `SEARCH` was slower than in run 1 on all three tables (same partitions); mean of both runs 1,983.1 ms (-46.1% vs .tweaked). See `snowflake/LABOUR_REPORT.md`, section "2026-10-25: Repeat runs".

With search optimization (2026-10-25, zero-copy clone `variant_schema_ordered_cluster_day_level_source_hour_clone_sos`, `schema_16.sql`: `EQUALITY(ClientRequestId)` + `FULL_TEXT` on the seven columns; build 0.854 credits): 17,800.7 ms against 27,780.2 ms on the reference clone without search optimization (`schema_15.sql`) in the same batch (`2026-10-25_21-39-54`, -35.9%). Q05 9,724.5 -> 273.2 ms (32 instead of 5,663 partitions), Q04 3,751.0 -> 1,723.0 ms (178 instead of 479 partitions); Q01, Q02, Q10 and Q13 slower (little or no pruning). The run is from the environment after the Enterprise upgrade, which is about 10% slower than earlier runs. See `snowflake/LABOUR_REPORT.md`, section "2026-10-25 (night): setupB and setupC with search optimization".

Repeat run with search optimization (2026-10-26, `2026-10-26_13-10-15`, server version 10.38.102, reference clone directly before): 16,976.6 ms against 28,249.6 ms on the reference clone (-39.9%; first run -35.9%). Q05 9,768.9 -> 225.2 ms, Q04 3,644.8 -> 1,679.7 ms. All result rows match the first run. See `snowflake/LABOUR_REPORT.md`, section "2026-10-26 (afternoon): repeat runs with search optimization".
