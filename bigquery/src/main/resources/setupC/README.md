# setupC

`setupB` (`Properties` as `JSON`) for a table whose durations inside `Properties` are stored as integers, whole microseconds, instead of the duration text `[d.]hh:mm:ss[.fffffff]`: the duration parser of Q13, Q14 and Q15 is replaced by an integer read.

Meant for `cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur` (`schema_16.sql`, `ingest_16.sql`: the table of `schema_15.sql` with `duration`, `downloadDuration`, `cpuTime` converted at the fill with the queries' parser). On the table of `schema_15.sql` (duration text), these three queries would fail (the cast of a duration text to `INT64` fails).

## Changes against `setupB`

| Query | `setupB` | `setupC` |
|---|---|---|
| Q13 | `(case when starts_with(json_value(Properties, '$.duration'), '1.') then time_diff(...) + 86400000000 else time_diff(...) end) / 1000000` | `cast(json_value(Properties, '$.duration') as int64) / 1000000` |
| Q14 | `... / ((case ... '$.downloadDuration' ... end) / 1000000)` | `... / (cast(json_value(Properties, '$.downloadDuration') as int64) / 1000000)` |
| Q15 | `(case ... '$.cpuTime' ... end) as CpuTimeUs` | `cast(json_value(Properties, '$.cpuTime') as int64) as CpuTimeUs` |

Each with a three-line comment at the top instead of `setupB`'s. All other lines and files are identical to `setupB`.

## Semantics

Same as `setupB`, including the stored form of the lists in single quotes (`{"array": [...]}`; `JSON_SET` in `ingest_16.sql` leaves them unchanged, as they have no duration keys). The integers are the output of the same parser (`DurationUs` in `ingest_16.sql`: the general parser of `setupB` and `setupA.tweaked.2`, fraction truncated to microseconds, NULL for an unreadable value, stored as JSON null), so `setupC` computes the same `Duration`, `DownloadRate` and `CpuTimeUs` values as `setupB`. `json_value` returns a JSON number as its decimal text, which the cast converts; a missing key or JSON null gives NULL, as the parser does for an unreadable or NULL input.
