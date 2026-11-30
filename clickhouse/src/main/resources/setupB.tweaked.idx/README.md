# setupB.tweaked.idx

setupA.tweaked.idx for the table with `Properties` as JSON (`schema_15.sql`, `ingest_15.sql`, database `order_level_source_hour_message_idx_json_insert_by_time`). "B" stands for `Properties` as JSON. The table has the ordering key, the load order and the text index on `lower(Message)` of the table of setupA.tweaked.idx, a second text index on `lower(toString(Properties))`, and no type hints for the paths of `Properties`. The set also runs on the same table without the index on `Properties` (`schema_16.sql`, `ingest_16.sql`, database `order_level_source_hour_message_idx_json_2_insert_by_time`), where Q13's term search is evaluated row by row.

## Changes against setupA.tweaked.idx

Q04, Q13, Q14, Q15, Q17 and Q18 change; the other 13 files are byte-identical to setupA.tweaked.idx.

| Query | setupA.tweaked.idx | setupB.tweaked.idx |
|---|---|---|
| Q04 | `hasTokenCaseInsensitive(Properties, 'internal')` | `hasTokenCaseInsensitive(toString(Properties), 'internal')`; doesn't use the index on `lower(toString(Properties))` |
| Q13 | `hasTokenCaseInsensitive(Properties, 'parquet')`; `JSONExtract(Properties, 'rowCount', 'Nullable(UInt64)')`; `JSONExtractString(Properties, 'duration')` | `hasAnyTokens(lower(toString(Properties)), 'parquet')`, answered by the index (direct read); `Properties.rowCount::Nullable(UInt64)`; `ifNull(Properties.duration.:String, '')` |
| Q14 | `JSONExtract(Properties, 'compressedSize', 'Nullable(UInt64)')`; `JSONExtractString(Properties, 'downloadDuration')` | `Properties.compressedSize::Nullable(UInt64)`; `ifNull(Properties.downloadDuration.:String, '')` |
| Q15 | `JSONExtractString(Properties, 'cpuTime')` | `ifNull(Properties.cpuTime.:String, '')` |
| Q17 | `JSONExtract(if(IsCommand, '{}', Properties), 'rowCount', 'Nullable(UInt64)')` | `if(IsCommand, NULL, Properties.rowCount::Nullable(UInt64))` |
| Q18 | `JSONExtractString(P, 'format')`, `JSONExtract(P, 'rowCount', 'Nullable(UInt64)')` with `P = if(IsCommand, '{}', Properties)` | `if(IsCommand, '', ifNull(Properties.format.:String, ''))`, `if(IsCommand, NULL, Properties.rowCount::Nullable(UInt64))` |

## Semantics

- **Field access:** a path of `Properties` is a subcolumn of type `Dynamic` (JSON type documentation, "Reading JSON paths as sub-columns").
  - Numbers are converted to setupA's type with `::Nullable(UInt64)`. A missing path is `NULL`, as with `JSONExtract`. A stored type that can't be converted causes an error rather than a silent `NULL` (Dynamic type documentation, "Converting a Dynamic column to an ordinary column"). A negative value would be converted, where `JSONExtract` with `UInt64` presumably returns `NULL`; no such values are expected for sizes and row counts.
  - Strings are read with the subcolumn of the `String` type, `.:String`, which is `NULL` for a missing path or another type. `ifNull(..., '')` gives the `''` that `JSONExtractString` returns.
  - Command rows in Q17 and Q18 get `NULL` and `''`, the values setupA's `'{}'` gives.
- **Term search:** on the text of the JSON object, `toString(Properties)`.
  - The text contains the keys and values, as the original string did, but with keys sorted and spaces removed. That doesn't change the tokens.
  - The wrapper of the lists adds the key `array`, which contains neither `internal` nor `parquet`.
  - `hasAnyTokens(lower(...), ...)` in Q13 has the semantics of setupA.token (see its README); `hasTokenCaseInsensitive` in Q04 those of setupA.token.ci.
- **Q04's `select *`** returns `Properties` as the text of the JSON object, so its rows differ in form from setupA:
  - an empty string becomes `{}`;
  - the lists become `{"array":[...]}` with double quotes;
  - the objects are printed with sorted keys and without spaces.
