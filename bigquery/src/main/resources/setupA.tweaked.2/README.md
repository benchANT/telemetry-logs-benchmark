# setupA.tweaked.2

`setupA.tweaked` (`Properties` as `STRING`) with the general duration parser in Q13, Q14 and Q15, the same parser as in `setupB` (`Properties` as `JSON`), so that the comparison of `setupA.tweaked.2` with `setupB` measures only the type of `Properties`, not also the parser. Meant for `cluster_level_source_timestamp_idx_clientrequestid_noop` (`schema_11.sql`).

## Changes against `setupA.tweaked`

| Query | Change |
|---|---|
| Q13, Q14, Q15 | GigaOm's duration parser (`case when starts_with(v, '1.') then time_diff(cast(substr(v, 3, 15) as time), ...) + 86400000000 else ... end`) replaced by the general parser (below), for `duration`, `downloadDuration`, `cpuTime`; comment at the top |

All other files are byte-identical to `setupA.tweaked`. The parser text is identical in `setupA.tweaked.2`, `setupB` and `ingest_16.sql`.

## The general duration parser

The parser reads every duration of the form `[d.]hh:mm:ss[.f...]`, not only `hh:mm:ss...` and `1.hh:mm:ss...` as GigaOm's parser does. It truncates the fraction to microseconds, as GigaOm's parser, and returns NULL for anything else, as KQL's `totimespan` does for an invalid value. As `regexp_extract` allows only one capturing group, each part is read with the full anchored pattern:

```sql
if(not regexp_contains(v, r'^(?:\d+\.)?\d+:\d+:\d+(?:\.\d+)?$'), null,
  (((ifnull(cast(regexp_extract(v, r'^(\d+)\.\d+:\d+:\d+(?:\.\d+)?$') as int64), 0) * 24
      + cast(regexp_extract(v, r'^(?:\d+\.)?(\d+):\d+:\d+(?:\.\d+)?$') as int64)) * 60
      + cast(regexp_extract(v, r'^(?:\d+\.)?\d+:(\d+):\d+(?:\.\d+)?$') as int64)) * 60
      + cast(regexp_extract(v, r'^(?:\d+\.)?\d+:\d+:(\d+)(?:\.\d+)?$') as int64)) * 1000000
  + cast(substr(concat(ifnull(regexp_extract(v, r'^(?:\d+\.)?\d+:\d+:\d+\.(\d+)$'), ''), '000000'), 1, 6) as int64))
```

Tested on literals: the same microseconds as GigaOm's parser wherever that one works (`00:00:21.2715664` → 21,271,566; `1.06:30:00.1234567` → 109,800,123,456; `23:59:59.9999999`, `00:00:01`, `00:00:01.5`); additionally `2.03:04:05.5` → 183,845,500,000, `10.00:00:00` → 864,000,000,000, `25:00:00` → 90,000,000,000; `-00:00:01`, `abc`, `''` and NULL → NULL (GigaOm's parser fails the query on all of these except NULL).

## Semantics

Same as `setupA.tweaked`, except: durations beyond `[1.]hh:mm:ss[.f...]` (two or more days, hours above 23, any fraction length) are parsed instead of failing the query; values that don't match the pattern (e.g. a negative duration) become NULL instead of failing the query (KQL: a negative duration would be a negative timespan; whether the data contains any is not checked). All durations in the scopes of Q13-Q15 have the form `[1.]hh:mm:ss.fffffff`, so the results are expected to equal those of `setupA.tweaked`.
