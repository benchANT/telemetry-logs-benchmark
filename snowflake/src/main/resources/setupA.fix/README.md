# setupA.fix

`setupA` with the semantic corrections approved during the benchmark analysis and the follow-up review of 2026-10-23. Same table as setupA: `Properties` VARCHAR + query-time `PARSE_JSON`, time fields parsed at query time. Only the query files differ from setupA; schema and ingestion are unchanged.

## Changes vs setupA (14 queries)

Regex patterns in this README are shown as the regex itself; in the SQL files, backslashes are doubled inside the string literals.

| Query | Change |
|---|---|
| Q01 | Word boundaries in `Message` regexp: `.*\benabled\b.*` (was `.*enabled.*`) |
| Q02 | Word boundaries: `.*\bSafeArrayRankMismatch\b.*` |
| Q03 | `contains(lower(Message), 'ponse')` (was `'response'`) -- ADX filters on `contains 'PONSE'` |
| Q04 | Added `or regexp_like(Properties,'.*\bInternal\b.*', 'is')` -- KQL `where * has 'Internal'` searches all columns; `order by Timestamp desc` (was ascending) -- KQL `top` sorts descending by default |
| Q07 | Captures `Exception=([^;]*);`, `Message=([^;]*);` (was greedy `(.*);`) -- Snowflake regexes have no non-greedy quantifiers, so negated classes stop at the first `;` |
| Q10 | `timestampadd(day, 3, to_timestamp('2014-03-08 00:00:00'))` (was `timestamp '2014-03-08 12:00:00'`) |
| Q12 | Comment only: explains why exact `count(distinct ClientRequestId)` reproduces KQL `dcount` on this data |
| Q13 | Removed redundant `max(...) as max` duration column; case-insensitive filter `startswith(lower(Message), 'ingestioncompletionevent')`; `percentile_disc` instead of `percentile_cont` -- KQL `percentiles` targets the nearest-rank percentile, not an interpolated one |
| Q14 | `order by DownloadRate desc nulls last` -- KQL `top` puts nulls last, Snowflake `desc` puts them first |
| Q15 | TopNodesByCPU now `group by Node` with `max(<cpuTime>) as MaxCPU` (was `group by Node, cpuTime`, which picked top rows, not top nodes), ordered by `MaxCPU desc nulls last, Node desc nulls last`; outer select reordered to `time_slice(...) as time_bin, Node, avg(...) as AverageProcessTimeInSeconds` |
| Q16 | Single pass with `min_by`/`max_by` instead of ArgMax CTE + two left joins |
| Q17 | Table capture `regexp_substr(Message, '\$\$IngestionCommand table=([^ ]*) ', 1, 1, 'e', 1)` (was `'table=\w+'`); case-insensitive completion filter; `order by TotalRows desc nulls last` |
| Q18 | Same table capture; `l.Properties:format::string as Format`; quoted aliases `"Format"`, `"Table"`, `"Rows"`; case-insensitive completion filter; `row_number() over (partition by Format order by RowCount desc nulls last)` |
| Q19 | `regexp_substr(Message, 'path:(.*)', 1, 1, 'e', 1)` in both CTEs; case-insensitive `downloading file path:` / `ingestioncompletionevent` filters; `count(*) as "Count"` |

Queries 05, 06, 08, 09, 11 are byte-identical to setupA.

## Known deviations from the ADX originals

### `has` is emulated with `\b` regexps (underscore edge case)

ADX `has` is a case-insensitive whole-term match; the KQL docs define a term as a maximal sequence of alphanumeric characters. The queries emulate it with `regexp_like(<col>, '.*\b<term>\b.*', 'is')`. The regex word boundary `\b` treats `_` as a word character, so the two can only disagree where the term directly touches an underscore (e.g. `feature_enabled`), provided ADX splits terms at `_` -- the KQL docs don't state this explicitly.

| Query | ADX | setupA.fix |
|---|---|---|
| Q01 | `Message has 'enabled'` | `regexp_like(Message, '.*\benabled\b.*', 'is')` |
| Q02 | `Message has 'safeArrayRankMismatch'` | `regexp_like(Message, '.*\bSafeArrayRankMismatch\b.*', 'is')` |
| Q04 | `* has 'Internal'` | same pattern on all seven columns, including `Properties` |
| Q10 | `Message has 'downloaded'` | `regexp_like(Message, '.*\bDownloaded\b.*', 'is')` |
| Q13 | `Properties has 'parquet'` | `regexp_like(Properties, '.*\bparquet\b.*', 'is')` |

Impact on this dataset: none. Checked on 2026-10-23 against the setupA table: within each query's filters, the number of rows on which the `\b` predicate and the separator-based predicate `(.*[^A-Za-z0-9])?<term>([^A-Za-z0-9].*)?` (flags `'is'`, treats `_` as a separator) disagree is 0 for all five queries. The queries are therefore kept as they are. Should the data change, the separator-based pattern is the drop-in replacement (Snowflake regexes support no lookarounds).

### KQL `parse` is emulated with `regexp_substr` (Q07, Q17, Q18, Q19)

KQL `parse` (simple mode) captures each string column up to the next literal; on a failed match the extended columns are empty. (The KQL docs say that the calculated columns "return `null` values for unsuccessfully parsed strings" (parse operator), and that "the `string` data type doesn't support null values" (null values); for the string columns of these queries, that is an empty string.) Snowflake's regex functions don't support non-greedy quantifiers (Snowflake docs), so the captures use negated character classes to stop at the first delimiter.

| Query | ADX | setupA.fix |
|---|---|---|
| Q07 | `parse Message with 'Exception=' ExeptionType ';' * 'Message=' ExceptionMessage ';' *` | `regexp_substr(Message, 'Exception=([^;]*);', 1, 1, 'e', 1)` and `regexp_substr(Message, 'Message=([^;]*);', 1, 1, 'e', 1)` |
| Q17, Q18 | `parse Message with '$$IngestionCommand table=' Table ' ' *` | `regexp_substr(Message, '\$\$IngestionCommand table=([^ ]*) ', 1, 1, 'e', 1)` |
| Q19 | `parse Message with * 'path:' path` | `regexp_substr(Message, 'path:(.*)', 1, 1, 'e', 1)` |

Remaining differences, each requiring a specific message shape:

- Line breaks: `[^;]*` and `[^ ]*` cross line breaks, `.` in `path:(.*)` stops at one; the KQL docs don't say whether `parse` captures cross line breaks.
- Q07: `Message=` is searched from the start of the message, whereas KQL searches only after the `;` that ends the exception type.
- Q07: the two values are extracted independently; KQL's `parse` is all-or-nothing (if either part fails, both columns are empty). Kept by decision; no effect on this dataset (see below).
- Q19: with several `path:` in one message Snowflake uses the first; which occurrence KQL's leading `*` selects isn't documented. On a failed match KQL yields an empty `path`, which joins with other empty values; Snowflake yields NULL, which never joins.

Impact on this dataset, checked on 2026-10-23 against the setupA table within each query's filters: no message with a line break in Q17/Q18 and Q19 (confirmed on 2026-11-10); the messages of Q07, however, are exception messages with a multi-line stack trace, and all 16,991 contain line breaks (CR LF; corrected on 2026-11-10, the check of 2026-10-23 had been recorded as 0). `Message=` follows on a later line than `Exception=`, but neither captured value contains a line break, so the result is unaffected and the open question whether KQL's `parse` captures cross line breaks doesn't arise; no `Message=` before `Exception=`, no repeated `Exception=` and no message in which only one of the two values is found (Q07); all 7,260 ingestion-command messages contain the exact prefix `$$IngestionCommand table=` once, followed by a space-terminated table name (Q17/Q18); no message with more than one `path:`, no completion event without `path:`, no empty path (Q19).

### Numeric conversions of `Properties` fields (Q13, Q14, Q17, Q18)

ADX converts `compressedSize` with `todouble` (Q14) and `rowCount` with `tolong` (Q13, Q17, Q18). The queries use `cast(... as int)` for both, which rounds non-integer values, so results could differ for fractional inputs.

Impact on this dataset: none. Checked on 2026-10-23 against the setupA table: every `compressedSize` in Q14's scope (1h window, `Component = 'DOWNLOADER'`) and every `rowCount` on completion events in Q13's 6h window and in Q17/Q18's 3-day `IMAGINEFIRST0` window is an integer.

### Missing values: NULL in Snowflake, empty string in ADX (Q11, Q12, Q15, Q17, Q18, Q19)

ADX string columns cannot hold null; a missing value is `''`. The Snowflake CSV load can produce NULL, which behaves differently: a NULL `Node` never passes `Node in (...)` (Q11, Q15); `count(distinct ClientRequestId)` ignores NULL while ADX's `dcount` counts `''` as a value (Q12); NULL `ClientRequestId`s never join, whereas ADX's `''` values would join each other (Q17, Q18); and `<>` against NULL is never true (Q19).

Impact on this dataset: none. Checked on 2026-10-23 against the setupA table: no NULL and no empty `ClientRequestId` or `Node` in Q11's 6h window (all levels), in Q12's 6h window (`Level = 'Error'`), or in the 5-day `IMAGINEFIRST0` window restricted to ingestion-command, completion and download messages (covers Q15 and the 3-day window of Q17-Q19).

### Duration parsing (Q13, Q14, Q15)

ADX converts `duration`, `downloadDuration` and `cpuTime` with `totimespan` (100 ns resolution). The queries parse the strings at query time and handle only the form `HH:MM:SS[.fffffff]` with an optional `1.` day prefix; any other form (two or more days, a `0.` prefix, negative values) makes `to_time` fail or is misparsed. Results are returned in seconds rather than as timespans.

Impact on this dataset: none. Checked on 2026-10-23 against the setupA table: every `duration` in Q13's scope, `downloadDuration` in Q14's scope and `cpuTime` in Q15's scope matches `[1.]HH:MM:SS[.fffffff]`.

Sub-microsecond precision: `timediff(microsecond, ...)` ignores the 7th fractional digit (Snowflake docs: "Smaller units are not used, so values are not rounded"), so values are truncated to whole microseconds. By decision (2026-10-23), the 7th digit is treated as a rounding artefact and not reproduced. Effect in the `.fix` run of 2026-10-23: Q13's percentiles and Q15's averages differ from setupC.fix (which rounds to the nearest microsecond at ingestion) by at most 1 µs, with the same sources and nodes. Q14's top 10 differs: the reported download rates lie between 15,728,641 and 15,728,691 B/s, so the 7th digit decides the ranking. setupA/B.fix and setupC.fix share 2 of their 10 sources, and neither necessarily matches ADX, which ranks on the 100 ns values.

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

Same as setupA -- the `.fix` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_08.sql` | VARCHAR Properties schema, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_08.sql` | Loads data with raw JSON strings in VARCHAR Properties |

## Benchmark result

Case 11 (2026-10-23, one run; latency = mean of iterations 11-20 of 20): 29,580.7 ms total, +1.5% vs setupA (Case 08 average, 29,140.8 ms). Per-query values and analysis: `snowflake/LABOUR_REPORT.md`, section "2026-10-23: Benchmark of the corrected `.fix` sets".

On the table without a clustering key (2026-11-09; `simple_schema`, created with `schema_01.sql` / `ingest_01.sql`, rows in the order of the input files; Enterprise Edition, server version 10.40.103; one run per warehouse): 147,957.9 ms on Gen1 Small (`GEN1_SMALL_DEFAULT`, batch `2026-11-09_18-00-20`) and 159,949.7 ms on Gen2 X-Small (`GEN2_XSMALL`, batch `2026-11-09_21-16-40` in `results/snowflake/1TB-XS_Gen2/`; +8.1%). Largest queries on Gen1 Small: Q02 36,053.8 ms, Q15 23,885.6 ms, Q18 15,170.8 ms, Q19 15,087.6 ms, Q17 14,768.9 ms, Q10 14,406.3 ms. All result rows match the run on the clustered table (`2026-10-23_12-52-40`), Q10 compared above its tie.

The uncorrected `setupA` took 102,966.3 ms on this table in October (Case 01 run 1, `2026-10-20_12-03-53`, Standard Edition, server version 10.38.100). The `.fix` run takes 44% longer while reading the same data; the source queries Q06, Q10, Q15 and Q17-Q19 take 51% to 115% longer. The query set isn't the cause: Q06 has the same text in both sets, scans the same 5,097 partitions and takes 55% longer. Whether the edition, the server version or something else is the cause can't be determined with the available data. See `snowflake/LABOUR_REPORT.md`, section "2026-11-09: vanilla, vanilla with search optimization and the best configuration on Gen1 Small and Gen2 X-Small".

Re-run on 2026-11-10 (batch `2026-11-10_20-47-11`, Gen1 Small, server version 10.40.103), on both tables without a clustering key: `simple_schema` (input order) 148,202.0 ms (+0.2% against 2026-11-09, +43.9% against October), `simple_schema_ordered` (time order) 198,348.7 ms (+11.5% against `setupA` in October, 177,937.4 ms). The slowdown of the input-ordered table persists and goes well beyond that of the time-ordered table; per GB read, Q10, Q15 and Q17-Q19 still need 8-25% less time in input order than in time order (about half in October). All result rows match. See `snowflake/LABOUR_REPORT.md`, section "2026-11-10 (night): re-run of the tables without a clustering key".
