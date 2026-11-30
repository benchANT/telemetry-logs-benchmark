# setupC

Queries operating on `Properties` as a **VARIANT (JSON)** column, with **time fields converted to integer microseconds at ingestion time**.

## What's different from setupB

At ingestion (`ingest_11.sql`), three time string fields are converted in-place from `[D.]HH:MM:SS.fffffff` strings to integer microseconds:

| Field | Before (string) | After (INT us) |
|-------|----------------|----------------|
| `duration` | `"01:57:45.8754298"` | `7065875430` |
| `cpuTime` | `"1.02:24:28.8417537"` | `95068841754` |
| `downloadDuration` | `"00:00:56.2909865"` | `56290987` |

Queries use `::int` to access the numeric values and divide by `1,000,000` where results need to be in seconds.

## Query changes (Q13, Q14, Q15)

| Query | setupB | setupC |
|-------|--------|--------|
| Q13 (4x) | `case when startswith(...) then timediff(...regexp_replace...) / 1e6 ... end` | `JProperties:duration::int / 1000000` |
| Q14 (1x) | Same pattern on `downloadDuration` | `compressedSize * 1000000 / JProperties:downloadDuration::int` |
| Q15 (2x) | Same pattern on `cpuTime` | `JProperties:cpuTime::int` (ordering), `avg(...) / 1000000` |

Q01-Q12, Q16-Q19 are identical to setupB.

## Associated files

| File | Purpose |
|------|---------|
| `schema_11.sql` | VARIANT Properties schema, same cluster key as schema_10, database `variant_schema_time_opt_ordered_cluster_day_level_source_hour` |
| `ingest_11.sql` | `TRY_PARSE_JSON` + in-place time string to INT microseconds conversion using `OBJECT_INSERT` with `update_flag=true` and `COALESCE` fallback |

## Notes

- Source data has 7 fractional digits (100ns precision). Storing microseconds (10^6) rounds to nearest -- max error 0.5us.
- Day prefix detection uses `position('.', s) < position(':', s)` -- correct for 0, 1, or 2+ days.
- `COALESCE` in `ingest_11.sql` prevents data loss: if `TRY_CAST` fails, the original string is preserved.
- Known deviation (decision of 2026-11-10: documented, the table is not refilled): the query-time parsers of the setupA* and setupB* sets truncate the 7th fractional digit, this conversion rounds it; and a value the conversion can't read stays a string instead of becoming NULL, so the queries' `::int` casts would fail on it. On this data set, every duration in the scope of Q13-Q15 is converted; the rounding changes Q13's percentiles and Q15's averages by at most 1 µs and decides Q14's top 10 (see `setupC.fix/README.md`, "Duration parsing").
- Q13's `regexp_like(Properties::string, '.*\bparquet\b.*', 'is')` is kept unchanged from setupB. A potential future optimization is `Properties:format::string = 'parquet'`.
