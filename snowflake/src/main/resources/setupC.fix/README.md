# setupC.fix

`setupC` with the semantic corrections approved during the benchmark analysis and the follow-up review of 2026-10-23. Same table as setupC: `Properties` VARIANT (JSON) with `duration`/`cpuTime`/`downloadDuration` converted to integer microseconds at ingestion time. Only the query files differ from setupC; schema and ingestion are unchanged.

This is a port of `setupA.fix`, adapted to the VARIANT column and the ingestion-time INT microseconds: Q13 keeps the `JProperties:duration::int` percentile expressions, Q15 uses `JProperties:cpuTime::int` (ordering on raw microseconds is equivalent to ordering on seconds), and Q14 keeps setupC's microsecond-based `DownloadRate` expression.

## Changes vs setupC (14 queries)

Regex patterns in this README are shown as the regex itself; in the SQL files, backslashes are doubled inside the string literals.

| Query | Change |
|---|---|
| Q01 | Word boundaries in `Message` regexp: `.*\benabled\b.*` (was `.*enabled.*`) |
| Q02 | Word boundaries: `.*\bSafeArrayRankMismatch\b.*` |
| Q03 | `contains(lower(Message), 'ponse')` (was `'response'`) -- ADX filters on `contains 'PONSE'` |
| Q04 | Added `or regexp_like(Properties::string,'.*\bInternal\b.*', 'is')` -- KQL `where * has 'Internal'` searches all columns (`::string` cast required for VARIANT); `order by Timestamp desc` (was ascending) -- KQL `top` sorts descending by default |
| Q07 | Captures `Exception=([^;]*);`, `Message=([^;]*);` (was greedy `(.*);`) -- Snowflake regexes have no non-greedy quantifiers, so negated classes stop at the first `;` |
| Q10 | `timestampadd(day, 3, to_timestamp('2014-03-08 00:00:00'))` (was `timestamp '2014-03-08 12:00:00'`) |
| Q12 | Comment only: explains why exact `count(distinct ClientRequestId)` reproduces KQL `dcount` on this data |
| Q13 | Removed redundant `max(JProperties:duration::int) / 1000000 as max` column; case-insensitive filter `startswith(lower(Message), 'ingestioncompletionevent')`; `percentile_disc` instead of `percentile_cont` over the integer microseconds, still divided by 1000000 afterwards -- KQL `percentiles` targets the nearest-rank percentile, not an interpolated one |
| Q14 | `order by DownloadRate desc nulls last` -- KQL `top` puts nulls last, Snowflake `desc` puts them first |
| Q15 | TopNodesByCPU now `group by Node` with `max(JProperties:cpuTime::int) as MaxCPU` (was `group by Node, cpuTime`, which picked top rows, not top nodes), ordered by `MaxCPU desc nulls last, Node desc nulls last`; outer select reordered to `time_slice(...) as time_bin, Node, avg(JProperties:cpuTime::int) / 1000000 as AverageProcessTimeInSeconds` |
| Q16 | Single pass with `min_by`/`max_by` instead of ArgMax CTE + two left joins |
| Q17 | Table capture `regexp_substr(Message, '\$\$IngestionCommand table=([^ ]*) ', 1, 1, 'e', 1)` (was `'table=\w+'`); case-insensitive completion filter; `order by TotalRows desc nulls last` |
| Q18 | Same table capture; `l.Properties:format::string as Format`; quoted aliases `"Format"`, `"Table"`, `"Rows"`; case-insensitive completion filter; `row_number() over (partition by Format order by RowCount desc nulls last)` |
| Q19 | `regexp_substr(Message, 'path:(.*)', 1, 1, 'e', 1)` in both CTEs; case-insensitive `downloading file path:` / `ingestioncompletionevent` filters; `count(*) as "Count"` |

Queries 05, 06, 08, 09, 11 are byte-identical to setupC.

## Known deviations from the ADX originals

### `has` is emulated with `\b` regexps (underscore edge case)

ADX `has` is a case-insensitive whole-term match; the KQL docs define a term as a maximal sequence of alphanumeric characters. The queries emulate it with `regexp_like(<col>, '.*\b<term>\b.*', 'is')`. The regex word boundary `\b` treats `_` as a word character, so the two can only disagree where the term directly touches an underscore (e.g. `feature_enabled`), provided ADX splits terms at `_` -- the KQL docs don't state this explicitly.

| Query | ADX | setupC.fix |
|---|---|---|
| Q01 | `Message has 'enabled'` | `regexp_like(Message, '.*\benabled\b.*', 'is')` |
| Q02 | `Message has 'safeArrayRankMismatch'` | `regexp_like(Message, '.*\bSafeArrayRankMismatch\b.*', 'is')` |
| Q04 | `* has 'Internal'` | same pattern on all seven columns, including `Properties::string` |
| Q10 | `Message has 'downloaded'` | `regexp_like(Message, '.*\bDownloaded\b.*', 'is')` |
| Q13 | `Properties has 'parquet'` | `regexp_like(Properties::string, '.*\bparquet\b.*', 'is')` |

Impact on this dataset: none. Checked on 2026-10-23 against the setupA table, which holds the same rows (setupC's converted duration fields contain neither term): within each query's filters, the number of rows on which the `\b` predicate and the separator-based predicate `(.*[^A-Za-z0-9])?<term>([^A-Za-z0-9].*)?` (flags `'is'`, treats `_` as a separator) disagree is 0 for all five queries. The queries are therefore kept as they are. Should the data change, the separator-based pattern is the drop-in replacement (Snowflake regexes support no lookarounds).

### KQL `parse` is emulated with `regexp_substr` (Q07, Q17, Q18, Q19)

KQL `parse` (simple mode) captures each string column up to the next literal; on a failed match the extended columns are empty. (The KQL docs say that the calculated columns "return `null` values for unsuccessfully parsed strings" (parse operator), and that "the `string` data type doesn't support null values" (null values); for the string columns of these queries, that is an empty string.) Snowflake's regex functions don't support non-greedy quantifiers (Snowflake docs), so the captures use negated character classes to stop at the first delimiter.

| Query | ADX | setupC.fix |
|---|---|---|
| Q07 | `parse Message with 'Exception=' ExeptionType ';' * 'Message=' ExceptionMessage ';' *` | `regexp_substr(Message, 'Exception=([^;]*);', 1, 1, 'e', 1)` and `regexp_substr(Message, 'Message=([^;]*);', 1, 1, 'e', 1)` |
| Q17, Q18 | `parse Message with '$$IngestionCommand table=' Table ' ' *` | `regexp_substr(Message, '\$\$IngestionCommand table=([^ ]*) ', 1, 1, 'e', 1)` |
| Q19 | `parse Message with * 'path:' path` | `regexp_substr(Message, 'path:(.*)', 1, 1, 'e', 1)` |

Remaining differences, each requiring a specific message shape:

- Line breaks: `[^;]*` and `[^ ]*` cross line breaks, `.` in `path:(.*)` stops at one; the KQL docs don't say whether `parse` captures cross line breaks.
- Q07: `Message=` is searched from the start of the message, whereas KQL searches only after the `;` that ends the exception type.
- Q07: the two values are extracted independently; KQL's `parse` is all-or-nothing (if either part fails, both columns are empty). Kept by decision; no effect on this dataset (see below).
- Q19: with several `path:` in one message Snowflake uses the first; which occurrence KQL's leading `*` selects isn't documented. On a failed match KQL yields an empty `path`, which joins with other empty values; Snowflake yields NULL, which never joins.

Impact on this dataset, checked on 2026-10-23 against the setupA table (same rows) within each query's filters: no message with a line break in Q17/Q18 and Q19 (confirmed on 2026-11-10); the messages of Q07, however, are exception messages with a multi-line stack trace, and all 16,991 contain line breaks (CR LF; corrected on 2026-11-10, the check of 2026-10-23 had been recorded as 0). `Message=` follows on a later line than `Exception=`, but neither captured value contains a line break, so the result is unaffected and the open question whether KQL's `parse` captures cross line breaks doesn't arise; no `Message=` before `Exception=`, no repeated `Exception=` and no message in which only one of the two values is found (Q07); all 7,260 ingestion-command messages contain the exact prefix `$$IngestionCommand table=` once, followed by a space-terminated table name (Q17/Q18); no message with more than one `path:`, no completion event without `path:`, no empty path (Q19).

### Numeric conversions of `Properties` fields (Q13, Q14, Q17, Q18)

ADX converts `compressedSize` with `todouble` (Q14) and `rowCount` with `tolong` (Q13, Q17, Q18). The queries use `cast(... as int)` for both, which rounds non-integer values, so results could differ for fractional inputs.

Impact on this dataset: none. Checked on 2026-10-23 against the setupA table (same rows; setupC's ingestion converts only the duration fields): every `compressedSize` in Q14's scope (1h window, `Component = 'DOWNLOADER'`) and every `rowCount` on completion events in Q13's 6h window and in Q17/Q18's 3-day `IMAGINEFIRST0` window is an integer.

### Missing values: NULL in Snowflake, empty string in ADX (Q11, Q12, Q15, Q17, Q18, Q19)

ADX string columns cannot hold null; a missing value is `''`. The Snowflake CSV load can produce NULL, which behaves differently: a NULL `Node` never passes `Node in (...)` (Q11, Q15); `count(distinct ClientRequestId)` ignores NULL while ADX's `dcount` counts `''` as a value (Q12); NULL `ClientRequestId`s never join, whereas ADX's `''` values would join each other (Q17, Q18); and `<>` against NULL is never true (Q19).

Impact on this dataset: none. Checked on 2026-10-23 against the setupA table (same rows): no NULL and no empty `ClientRequestId` or `Node` in Q11's 6h window (all levels), in Q12's 6h window (`Level = 'Error'`), or in the 5-day `IMAGINEFIRST0` window restricted to ingestion-command, completion and download messages (covers Q15 and the 3-day window of Q17-Q19).

### Duration parsing (Q13, Q14, Q15)

ADX converts `duration`, `downloadDuration` and `cpuTime` with `totimespan` (100 ns resolution). setupC converts them to integer microseconds at ingestion (`ingest_11.sql`, any number of days, rounded to the nearest microsecond); a value the conversion cannot parse stays a string and would make the queries' `::int` casts fail. Results are returned in seconds rather than as timespans.

Impact on this dataset: none. Checked on 2026-10-23 against the source strings in the setupA table (same rows): every `duration` in Q13's scope, `downloadDuration` in Q14's scope and `cpuTime` in Q15's scope matches `[1.]HH:MM:SS[.fffffff]`, a form the ingestion conversion handles.

Sub-microsecond precision: the ingestion rounds away the 7th fractional digit. By decision (2026-10-23), it is treated as a rounding artefact and not reproduced. Effect in the `.fix` run of 2026-10-23: Q13's percentiles and Q15's averages differ from setupA/B.fix (which truncate to whole microseconds) by at most 1 µs, with the same sources and nodes. Q14's top 10 differs: the reported download rates lie between 15,728,641 and 15,728,691 B/s, so the 7th digit decides the ranking. setupC.fix and setupA/B.fix share 2 of their 10 sources, and neither necessarily matches ADX, which ranks on the 100 ns values.

Kept as a known deviation by decision (2026-11-10): the setupC table is not refilled with a truncating conversion. The rounding at ingestion and the string fallback for unreadable values (instead of NULL) remain; see `snowflake/LABOUR_REPORT.md`, section "2026-11-10: decisions on the open items".

### Approximate aggregates in ADX (Q12, Q13)

- Q12: KQL `dcount` is a HyperLogLog estimate; per the KQL docs it counts exactly up to 1000 distinct values at the default accuracy. The query uses exact `count(distinct ClientRequestId)`. Hourly cardinality in Q12's window stays well below 1000 (checked 2026-10-23), so the results are identical; `count(distinct)` was also faster than `approx_count_distinct` (about 80 ms vs 110 ms).
- Q13: KQL `percentiles` returns a T-Digest estimate of the nearest-rank percentile (rank error capped at 1%, worst at the median; the returned value may not occur in the data). The query computes the exact nearest-rank percentile with `percentile_disc`, so values can differ from ADX within ADX's estimation error.

### Output shape (not a semantic difference)

The result values match ADX, but the shape of the result sets differs. This only matters when results are compared across engines automatically; aligning it is out of scope (decided 2026-10-23).

- Column names: unnamed `count(*)` where ADX returns `Count` (Q01, Q02, Q03, Q05, Q06); `ExceptionType` / `ExceptionCount` vs ADX `ExeptionType` (sic) / `Count` (Q07); `Collate(Level, '')` vs `Level` (Q08); `Count` vs `count_` (Q11); `bin` / `dcount` vs `Timestamp` / `dcount_ClientRequestId` (Q12); `percentiles50/90/95` vs ADX's generated percentile column names (Q13); `time_bin` vs `Timestamp` (Q15); `icTable` vs `Table` (Q17).
- Letter case: Snowflake returns unquoted identifiers in upper case; only Q18 and Q19 quote their aliases.
- Types: Q13's percentiles and Q15's averages are seconds (number) instead of timespans.
- Row order: Q03, Q12 and Q15 add an `ORDER BY`; ADX's `summarize` output is unordered. The content is the same.

### Ties in Q10 (not a semantic difference)

Q10's `top 10 by Count` cuts through a tie: in the `.fix` run of 2026-10-23, 4 groups have `Count = 3` and the remaining 6 slots are filled from groups with `Count = 2`. Neither the KQL docs for `top` nor the Snowflake docs for `ORDER BY`/`LIMIT` say which tied rows are returned, so the result is not unique in either engine. setupA/B/C.fix returned the same 4 groups with `Count = 3` but different groups with `Count = 2`.

## Associated files

Same as setupC -- the `.fix` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_11.sql` | VARIANT Properties schema, same cluster key as schema_10, database `variant_schema_time_opt_ordered_cluster_day_level_source_hour` |
| `ingest_11.sql` | `TRY_PARSE_JSON` + in-place time string to INT microseconds conversion using `OBJECT_INSERT` with `update_flag=true` and `COALESCE` fallback |

## Benchmark result

Case 14 (2026-10-23, one run; latency = mean of iterations 11-20 of 20): 29,884.0 ms total, -0.7% vs setupC (Case 10, 30,089.6 ms). Per-query values and analysis: `snowflake/LABOUR_REPORT.md`, section "2026-10-23: Benchmark of the corrected `.fix` sets".

Repeat run 2026-10-25 (`2026-10-25_11-48-45`): 29,348.7 ms total (-1.8% vs the earlier run(s)); mean of all runs 29,616.4 ms. All repeat runs of the setupC variants were faster on that day, so the value isn't directly comparable with setupA and setupB of 2026-10-23. See `snowflake/LABOUR_REPORT.md`, section "2026-10-25: Repeat runs".
