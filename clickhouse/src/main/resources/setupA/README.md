# setupA

The ClickHouse base query set: `Properties` stored as text (`String`). The queries are semantically equivalent to the ADX queries of the original benchmark, with the deviations listed below.

## Table

| File | Content |
|---|---|
| `schema_00.sql` | database `basic`, table `logs`: `Timestamp DateTime64(7)`; `Source`, `Node`, `Level`, `Component` as `LowCardinality(String)`; `ClientRequestId`, `Message`, `Properties` as `String`; `PARTITION BY toYYYYMMDD(Timestamp)`; no `ORDER BY` key, no indexes |
| `ingest_00.sql` | load from S3, one `INSERT` per day (2014-03-08 .. 2014-03-16), timestamps parsed with all 7 fractional digits |

## Mapping of ADX operators

The same ADX operator is always mapped to the same ClickHouse expression.

| ADX | ClickHouse | Queries |
|---|---|---|
| `between(t .. span)` | `Timestamp between toDateTime64('<t>', 6, 'UTC') and toDateTime64('<t>', 6, 'UTC') + INTERVAL n UNIT` (both inclusive; the literals have 6 digits, the bounds are whole seconds) | all with a time window |
| `==`, `in`, `!=` (case-sensitive) | `=`, `in`, `<>` | Q01, Q02, Q05–Q07, Q10–Q19 |
| `has 'term'` | `match(col, '(?i)\\bterm\\b')` (search term in ADX's spelling) | Q01, Q02, Q04, Q10, Q13 |
| `startswith 'x'` | `startsWithCaseInsensitiveUTF8(col, 'x')` | Q03, Q07, Q13, Q15, Q17, Q18, Q19 |
| `contains 'x'` | `positionCaseInsensitiveUTF8(col, 'x') > 0` | Q03 |
| `parse` (simple mode) | one `extract`/`extractGroups` regex: `(?s)`; `^` if the pattern starts with a literal; lazy `(.*?)` up to the next literal; `.*?` for `*`; a last column without a following literal as `(.*)` | Q07, Q17, Q18, Q19 |
| `tolong`/`todouble` of a numeric `Properties` field | `JSONExtract(Properties, '<key>', 'Nullable(UInt64)')` (the values are integers in the JSON) | Q13, Q14, Q17, Q18 |
| `tostring(Properties.format)` | `JSONExtractString(Properties, 'format')` (`''` if missing, as in ADX) | Q18 |
| `totimespan` of a duration (decided per query) | regex parser for `[d.]hh:mm:ss[.fffffff]` to whole microseconds (7th digit truncated), `NULL` if missing or unparseable; reported in seconds | Q13, Q14, Q15 |
| `percentiles(x, p...)` | exact nearest-rank percentile: `arraySort(groupArray(x))[intDiv(p * n + 99, 100)]` | Q13 |
| `dcount` | `count(distinct ...)` (`uniqExact` by default) | Q12 |
| `arg_min`, `arg_max` | `argMin`, `argMax` | Q16 |
| `top N by x`, `order by x desc` + `take N` | `order by x desc limit N`, with an explicit `nulls last` where `x` can be NULL | Q04, Q07, Q09, Q10, Q11, Q14, Q15, Q16, Q17 |
| `top-nested N of a by agg` | `row_number() over (partition by ... order by agg desc nulls last) <= N` | Q18 |
| `bin(Timestamp, 1h)` / `5m` | `toStartOfHour(Timestamp)` / `toStartOfFiveMinutes(Timestamp)` | Q12, Q15 |
| `count`, `summarize count()` | `count(*) as Count` | Q01–Q03, Q05–Q11, Q19 |

Column names follow ADX, with corrected spelling (`ExceptionType` instead of ADX's `ExeptionType`). Kept port names: `Count` in Q11 (ADX: `count_`), `bin` and `dcount` in Q12, `P50`/`P90`/`P95` in Q13, `bin` and `AverageProcessTimeInSeconds` (seconds) in Q15, `icTable` in Q17/Q18, `RowCount` in Q18.

## Semantics and known deviations from ADX

- **`has` with `\b`.** KQL defines a term as a "maximal sequence of alphanumeric characters"; whether `_` separates terms is not stated. RE2's `\b` treats `_` as a word character.
- **`parse` mapping inferred, not documented.** The KQL documentation does not describe simple mode in detail (anchoring, line breaks, capture extent).
  - Anchoring: patterns that start with a literal are anchored at the start of the input, as in KQL.
  - Line breaks: `*` crosses line breaks (`(?s)`), because Q07's `Message=` follows on a later line. Q19's last column therefore runs to the end of the message.
- **Case-insensitive functions.** The UTF-8 variants fold case beyond ASCII; KQL's case-insensitive operators are documented as ASCII-only. No effect is expected for the ASCII search terms used.
- **Percentiles (Q13).** ADX returns a T-Digest estimate of the nearest-rank percentile (rank error at most 1%); the query computes the exact nearest-rank percentile.
- **`dcount` (Q12).** Exact here; KQL's `dcount` counts exactly up to 1,000 values at the default accuracy, and the hourly counts are about 370–410.
- **Durations (Q13–Q15).** Truncated to whole microseconds; ADX keeps 100 ns. Q14's top 10 depends on the 7th digit, because the top rates differ by only a few hundred B/s.
- **Ties.** Which tied rows are returned is not defined in KQL or ClickHouse: Q10's top 10 cuts through a tie (4 groups with `Count = 3`, many with `Count = 2`); whether the cut-offs of Q11 (top 10 nodes) and Q16 (top 5 sources) fall into a tie has not been checked; `argMin`/`argMax` and `top-nested` pick arbitrarily among equal values.
- **Missing values.** Text columns are non-nullable `String`, so missing values are `''`, as in ADX.
- **Row order added.** Q03 (`Component`), Q12 and Q15 (`bin`) are sorted; ADX's `summarize` output is unordered.
- **Output types.** Q13–Q15 report durations in seconds instead of timespans.
