# prod.min

The plain query set `setupA`, changed only as far as the `JSON` type requires. Only the queries that fail on a table with `Properties` as `JSON` are changed; the set contains no tuning.

Meant for the tables with `Properties` as `JSON` and the durations inside it as integers (whole microseconds): `production_json_idx` (`schema_17.sql`, `ingest_17.sql`), `production_json_dataidx` (`schema_18.sql`, `ingest_18.sql`), `production_json_dataidx_hour` (`schema_19.sql`, `ingest_19.sql`), `production_json_hour` (`schema_20.sql`) and `production_json_idx_hour` (`schema_21.sql`, `ingest_21.sql`).

**Not based on `setupC`.** `setupC` has the same kind of `JSON` changes, but it derives from `setupB`, and that from `setupA.tweaked`, the tuned set. The tuned set includes `SEARCH` in Q02, rewrites of Q03, Q07, Q15 and Q17-Q19, and the general duration parser.

## Which queries the `JSON` type breaks

`setupA` unchanged on a `JSON` table:

*   **Types:** Q04 and Q13 fail with `No matching signature for function REGEXP_CONTAINS Argument types: JSON, STRING`. The other 17 validate.
*   **At run time:** `setupA`'s duration parser (Q13, Q14, Q15) casts the duration text to `TIME`. On an integer it fails with `Invalid time string "1234567"`.
*   **Field reads (Q13-Q15, Q17, Q18):** `json_value` instead of `json_extract_scalar`. `json_extract_scalar` would still work: the JSON functions reference documents a second signature for `JSON` input, `JSON_EXTRACT_SCALAR(json_expr[, json_path])`, and a test on literals returned `parquet` for a JSON string, `1234567` for a JSON number, and NULL for a missing key and for a SQL NULL. It isn't the intended way to read a `JSON` column, though:
    *   The reference lists it among the "Legacy extractors": "This function is deprecated. Consider using JSON\_VALUE." It also says: "While these functions are supported by GoogleSQL, we recommend using the standard extractor functions."
    *   The page "Work with JSON data in GoogleSQL" doesn't mention it. For values as strings, it names `JSON_VALUE` ("extracts a scalar value and returns it as a SQL string"), or the field access operator plus a typed converter (`STRING`, `INT64`, ...).
    *   `json_value` swaps only the function name; `setupA`'s casts stay. The converters (`INT64(Properties.rowCount)`) would rewrite more of each expression, and their handling of a JSON `null` hasn't been checked.
    *   `setupB` and `setupC` use the same form.
    *   Neither page says whether the choice of function affects which shredded fields are read.

## Changes against `setupA`

| Query | `setupA` | `prod.min` |
| --- | --- | --- |
| Q04 | `regexp_contains(Properties, r"(?i)\bInternal\b")` | `regexp_contains(to_json_string(Properties), r"(?i)\bInternal\b")` |
| Q13 | GigaOm's parser on `json_extract_scalar(Properties, '$.duration')`, `/ 1000000` | `cast(json_value(Properties, '$.duration') as int64) / 1000000` |
| Q13 | `cast(json_extract_scalar(Properties, '$.rowCount') as int64)` | `cast(json_value(Properties, '$.rowCount') as int64)` |
| Q13 | `regexp_contains(Properties, r"(?i)\bparquet\b")` | `regexp_contains(to_json_string(Properties), r"(?i)\bparquet\b")` |
| Q14 | `cast(json_extract_scalar(Properties, '$.compressedSize') as int64) / ((<GigaOm's parser on '$.downloadDuration'>) / 1000000)` | `cast(json_value(Properties, '$.compressedSize') as int64) / (cast(json_value(Properties, '$.downloadDuration') as int64) / 1000000)` |
| Q15 | `<GigaOm's parser on '$.cpuTime'> as CpuTimeUs` | `cast(json_value(Properties, '$.cpuTime') as int64) as CpuTimeUs` |
| Q17 | `cast(json_extract_scalar(l.Properties, '$.rowCount') as int64)` | `cast(json_value(l.Properties, '$.rowCount') as int64)` |
| Q18 | `json_extract_scalar(l.Properties, '$.format')`, `cast(json_extract_scalar(l.Properties, '$.rowCount') as int64)` | `json_value(l.Properties, '$.format')`, `cast(json_value(l.Properties, '$.rowCount') as int64)` |

*   Each changed query has a comment at the top.
*   Outside the comments, only the lines in the table differ from `setupA`. The other 13 queries are byte-identical, and no `json_extract_scalar` is left.
*   In Q13-Q15, the changed lines are identical to `setupC`'s.

## Semantics

Same as `setupA` (including its known deviations from ADX), with these differences:

*   **Term searches over `Properties` (Q04, Q13).** `regexp_contains` needs a `STRING`, and `to_json_string(Properties)` produces the compact JSON text of the stored value, not the text in the files.
    *   The text has no whitespace, and escapes are normalized. The documentation says of the `JSON` type: "The order of the members of an object isn't guaranteed or preserved." None of this moves the word boundaries of a whole-word search.
    *   The durations appear as integers: `"duration":1234567` instead of `"duration":"00:00:01.2345678"`. This changes only terms made of digits, not `Internal` or `parquet`.
    *   The URL lists (about 0.04% of the values) appear as `{"array":["https://...", ...]}`: the added word `array` and double instead of single quotes. The URLs themselves are unchanged.
    *   An empty `Properties` is SQL NULL, as in `setupA`, so its term search doesn't match.
    *   In Q04's window, all 24 result rows have an empty `Properties`.
*   **Durations (Q13, Q14, Q15).** The integers were computed at ingestion (`duration_us` in the load files) with the general parser of `setupA.tweaked.2`: any day count, fraction truncated to whole microseconds.
    *   For the form `[1.]hh:mm:ss[.f]`, which `setupA`'s parser handles, both give the same microseconds.
    *   Durations of two or more days: `setupA` would fail the query, `prod.min` reads the value. At ingestion, every duration was converted to a JSON number.
    *   A value the ingestion couldn't parse would have stayed text, and the cast would fail the query, as `setupA`'s parser would.
    *   The column types are unchanged: `Duration` and `DownloadRate` are `FLOAT64`, `CpuTimeUs` is `INT64`.
*   **Field reads (`json_value`).** `json_value` returns a JSON scalar as a SQL `STRING`, without the outer quotes, and SQL NULL for a missing key or a JSON `null` (as in `setupB` and `setupC`). Numbers come back as their decimal text, which `setupA`'s `cast(... as int64)` converts as before. `format` comes back without quotes (e.g. `parquet`), as `json_extract_scalar` returned it from the text.
*   **Q04's output.** `select *` returns `Properties` as a `JSON` value instead of the loaded text. For the 24 result rows it is NULL.
