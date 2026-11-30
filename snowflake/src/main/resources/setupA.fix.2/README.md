# setupA.fix.2

`setupA.fix` with two further semantic corrections: a general duration parser in Q13-Q15, and the anchoring of KQL's `parse` in Q07, Q17 and Q18. Same table design as setupA.fix: `Properties` VARCHAR + query-time `PARSE_JSON`. Only the query files differ; the set runs on the search-optimized clone of the setupA table (`schema_14.sql`).

## Changes vs setupA.fix (6 queries)

| Query | setupA.fix | setupA.fix.2 |
|---|---|---|
| Q07 | `regexp_substr(Message, 'Exception=([^;]*);', 1, 1, 'e', 1)` | `regexp_substr(Message, '^Exception=([^;]*);', 1, 1, 'e', 1)` |
| Q13 | `duration`: `case when startswith(x, '1.') then timediff(microsecond, to_time('00:00:00'), to_time(...)) / 1000000 + 24*3600 else ... end` (3x) | general duration parser (below) (3x) |
| Q14 | the same for `downloadDuration` (1x) | general duration parser (1x) |
| Q15 | the same for `cpuTime` (2x) | general duration parser (2x) |
| Q17, Q18 | `regexp_substr(Message, '\$\$IngestionCommand table=([^ ]*) ', 1, 1, 'e', 1)` | `regexp_substr(Message, '^\$\$IngestionCommand table=([^ ]*) ', 1, 1, 'e', 1)` |

Regex patterns in this table are shown as the regex itself; in the SQL files, backslashes are doubled inside the string literals. All other files are byte-identical to setupA.fix.

## The general duration parser (Q13, Q14, Q15)

setupA.fix (like all setupA* and setupB* sets) reads only `hh:mm:ss[.f]` with an optional `1.` day prefix; two or more days, a `0.` prefix or more than 23 hours fail or are misparsed. setupA.fix.2 parses with the anchored pattern `^(?:(\d+)\.)?(\d+):(\d+):(\d+)(?:\.(\d+))?$`, accepts any number of days, truncates the fraction to microseconds and gives NULL for anything else. `x` stands for `JProperties:duration`, `JProperties:downloadDuration` or `JProperties:cpuTime`:

```sql
((((coalesce(nullif(regexp_substr(x::string, P, 1, 1, 'e', 2), ''), '0')::int * 24
  + regexp_substr(x::string, P, 1, 1, 'e', 3)::int) * 60
  + regexp_substr(x::string, P, 1, 1, 'e', 4)::int) * 60
  + regexp_substr(x::string, P, 1, 1, 'e', 5)::int) * 1000000
  + substr(coalesce(regexp_substr(x::string, P, 1, 1, 'e', 7), '') || '000000', 1, 6)::int) / 1000000
-- P = '^(([0-9]+)[.])?([0-9]+):([0-9]+):([0-9]+)([.]([0-9]+))?$'
```

- Groups of `P`: 2 = days, 3 = hours, 4 = minutes, 5 = seconds, 7 = fractional digits. Non-capturing groups and `\d` are avoided; `[0-9]` and `[.]` need no escaping in the string literal.
- No match: `regexp_substr` returns NULL (Snowflake docs), so the hours, minutes and seconds are NULL and the whole expression is NULL.
- Days and fraction are optional. For an optional group that didn't participate in the match, Snowflake returns an empty string, not NULL (not stated in the docs; seen in the probe below). The `nullif(..., '')` is therefore required: without it, `''::int` would fail.
- The result is microseconds divided by `1000000`, the same type and value as setupA.fix's `timediff(microsecond, ...) / 1000000` wherever that one works (truncation of the 7th digit in both).

Probe on literals (no table read; the expression taken verbatim from `query14`, the value passed through `parse_json(...):d::string` as in the queries; setupA.fix's parser with `try_to_time` instead of `to_time`, so that its failures show as NULL instead of failing the query):

| Value | setupA.fix.2 (s) | setupA.fix's parser with `try_to_time` (s) |
|---|---:|---:|
| `00:00:21.2715664` | 21.271566 | 21.271566 |
| `1.06:30:00.1234567` | 109800.123456 | 109800.123456 |
| `23:59:59.9999999` | 86399.999999 | 86399.999999 |
| `00:00:01` | 1.000000 | 1.000000 |
| `00:00:01.5` | 1.500000 | 1.500000 |
| `2.03:04:05.5` | 183845.500000 | NULL |
| `10.00:00:00` | 864000.000000 | NULL |
| `25:00:00` | 90000.000000 | NULL |
| `0.01:00:00` | 3600.000000 | NULL |
| `-00:00:01`, `abc`, `''`, NULL, `1.2.03:04:05` | NULL | NULL |
| `01:02` | NULL | 3720.000000 |
| ` 00:00:01` (leading space) | NULL | 1.000000 |

NULL in the last column means that `to_time` can't read the value; whether the query with `to_time` then fails or returns NULL wasn't checked. Wherever setupA.fix works on the `[1.]hh:mm:ss[.f]` form, both give the same value. The general parser also reads any number of days, more than 23 hours and a `0.` prefix. Two forms that setupA.fix accepts give NULL now: `hh:mm` and a leading space (`to_time` accepts both). How KQL's `totimespan` treats these two forms wasn't checked; neither occurs in the scope of Q13-Q15 on this data set (see "Duration parsing" in `setupA.fix`).

## Anchoring of KQL `parse` (Q07, Q17, Q18)

KQL `parse` in simple mode matches its pattern from the start of the string; `regexp_substr` finds a pattern anywhere. Where the KQL pattern starts with a literal, setupA.fix.2 anchors it with `^`:

- Q07: `parse Message with 'Exception=' ExeptionType ';' * 'Message=' ExceptionMessage ';' *`. The `ExceptionType` capture is anchored. The `ExceptionMessage` capture stays as in setupA.fix (`Message=([^;]*);`, searched from the start of the message and extracted independently); see "KQL `parse` is emulated with `regexp_substr`" in `setupA.fix`.
- Q17, Q18: `parse Message with '$$IngestionCommand table=' Table ' ' *`.
- Q19 (`parse Message with * 'path:' path`) starts with `*` and isn't anchored in KQL either; unchanged.

Expected effect on this data set: none. All Q07 messages start with `Exception=`, and the filters of Q17 and Q18 (`startswith(lower(Message), '$$ingestioncommand')`) guarantee the prefix up to its letter case.

## Associated files

Only the query files differ from setupA.fix.

| File | Purpose |
|---|---|
| `schema_08.sql`, `ingest_08.sql` | setupA table: `Properties` as `VARCHAR`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`, filled from the base table in time order |
| `schema_14.sql` | zero-copy clone of the setupA table, with `EQUALITY(ClientRequestId)` and `FULL_TEXT` on the seven text columns (the table this set runs on) |
