# setupB

`setupA.tweaked` for `Properties` stored as `JSON` instead of `STRING`. The queries that touch `Properties` are adapted; all others are byte-identical to `setupA.tweaked`.

Meant for `cluster_level_source_timestamp_idx_clientrequestid_noop_json` (`schema_15.sql`, `ingest_15.sql`: the table of `schema_11.sql` with `Properties JSON`, filled from it by `INSERT ... SELECT` with the conversion described under "Semantics").

## Changes against `setupA.tweaked`

| Query | Change |
|---|---|
| Q04 | `regexp_contains(to_json_string(Properties), r"(?i)\bInternal\b")` instead of `regexp_contains(Properties, ...)`; comment at the top |
| Q13 | `json_value(Properties, '$.rowCount')` and `json_value(Properties, '$.duration')` (3x in the parser) instead of `json_extract_scalar(...)`; `regexp_contains(to_json_string(Properties), r"(?i)\bparquet\b")`; comment at the top |
| Q14 | `json_value(...)` instead of `json_extract_scalar(...)` for `compressedSize` and `downloadDuration` (4x; nothing else changed); comment at the top |
| Q15 | `json_value(...)` instead of `json_extract_scalar(...)` for `cpuTime` (3x in the parser; nothing else changed); comment at the top |
| Q17 | `json_value(if(IsCommand, null, Properties), '$.rowCount')` instead of `json_extract_scalar(...)` (1x; nothing else changed); comment at the top |
| Q18 | `json_value(...)` instead of `json_extract_scalar(...)` for `format` and `rowCount` (2x; nothing else changed); comment at the top |
| Q13, Q14, Q15 | general duration parser instead of GigaOm's: anchored regex `[d.]hh:mm:ss[.f...]`, any day count, fraction truncated to microseconds, NULL for anything else; the same parser as `setupA.tweaked.2` (see there for the expression) and `ingest_16.sql`; comment at the top |

The other queries (Q01-Q03, Q05-Q12, Q16, Q19) don't touch `Properties` and are byte-identical to `setupA.tweaked`. No `json_extract_scalar` call is left. Reference set with `Properties` as `STRING` and the same parser: `setupA.tweaked.2`.

## Semantics

Same as `setupA.tweaked`, with these differences:

- **Stored value of the lists (semantic gap).** About 0.04% of the `Properties` values are Python-style lists of blob URLs in single quotes, `['https://...json.gz', ...]`, which are not JSON; the JSON type rejects them. `ingest_15.sql` stores them as `{"array": [...]}`, the list with `'` replaced by `"` inside an object with the key `array`. All other values are stored as parsed (the JSON objects) or as SQL NULL. Consequences: Q04's `select *` returns these rows' `Properties` in this form instead of the original text, and the term searches of Q04 and Q13 run on `{"array":["https://...", ...]}`: the added word `array` and the changed quotes don't match `Internal` or `parquet`, and the URLs are unchanged. No field read (`json_value`) touches the lists.
- **Text searches over `Properties` (Q04).** `regexp_contains` needs a `STRING`; `to_json_string(Properties)` produces the compact JSON text of the stored value, not the loaded text: no whitespace; escapes normalized (`"`, `\` and control characters escaped); whether key order is kept is not documented. For whole-word searches this changes nothing: whitespace, key order and these escapes don't move word boundaries. A term written with Unicode escapes in the loaded text would be found differently. An empty `Properties` field (SQL NULL in the table of `schema_11.sql`) stays SQL NULL (`ingest_15.sql`); its term search then doesn't match, as in `setupA`. In Q04's window, all 24 result rows have an empty `Properties`, so no result row depends on it.
- **Field access (Q13).** `json_value` takes `JSON` input and "Extracts a JSON scalar value and converts it to a SQL `STRING` value", removing the outermost quotes; a missing key or JSON null gives SQL NULL, as `json_extract_scalar` on the JSON text. Numbers (`rowCount`) are stored as JSON numbers and returned as their decimal text, which the existing `cast(... as int64)` converts as before (a non-integer fails the cast in both forms; the scope holds only integers); durations are JSON strings and reach the parser unchanged.
- **Q17, Q18:** `if(IsCommand, null, Properties)` is a `JSON` value here (the `null` literal becomes a JSON NULL), so command rows are still not read; `format` is a JSON string, returned without quotes (e.g. `parquet`), as before.
- **Cost (Q13):** the field reads profit from the shredded storage (only the paths read), but the `parquet` search needs the whole text of `Properties` for every row that passes the other filters. Alternatives that avoid it change the semantics (`json_value(Properties, '$.format') = 'parquet'` checks one field; `search(Properties, 'parquet')` searches values only and tokenizes differently), so the exact form is kept.
