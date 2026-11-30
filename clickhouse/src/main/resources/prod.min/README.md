# prod.min

The plain query set `setupA`, changed only as far as the `JSON` type of `Properties` requires. Only the queries that read `Properties` are changed.

It runs on two tables with the same columns and data, which differ only in their indexes:

- `basic`'s layout: `Timestamp DateTime64(7)`, `LowCardinality` columns, day partitions, no `ORDER BY` key, rows in file order;
- `Properties` as `JSON` without type hints, the durations (`duration`, `cpuTime`, `downloadDuration`) inside it as integers (whole microseconds), an empty value as `{}`, the URL lists as `{"array": [...]}`.

| Configuration | Table | Indexes |
|---|---|---|
| first | `production_json_idx.logs` (`schema_17.sql`, `ingest_17.sql`) | seven text indexes (`splitByNonAlpha`): on the plain columns `Source`, `Node`, `Level`, `Component`, `ClientRequestId`, and on `lower(Message)` and `lower(toString(Properties))` |
| second | `production_json_dataidx.logs` (`schema_18.sql`, `ingest_18.sql`) | `minmax` on `Timestamp`, `set(0)` on `Source` and on `Level`, `bloom_filter(0.001)` on `ClientRequestId`, and the two text indexes on `lower(Message)` and `lower(toString(Properties))` |

The second configuration's indexes follow the data, not the queries.

The set is not based on `setupB.tweaked.idx`. That set has the same kind of `JSON` changes, but it derives from the tuned set `setupA.tweaked.idx` (token search, `quantilesExactLow`, the command-row filter in Q17/Q18, and others). `prod.min` contains no tuning and takes over only the forms for reading fields.

## Why the six queries change

- **Durations (Q13, Q14, Q15).** `setupA`'s parser applies a regex for `[d.]hh:mm:ss[.fffffff]` to the text of the field. An integer doesn't match it, so the parser would return NULL for every row. The integer is now read directly.
- **Field reads (Q13, Q14, Q17, Q18): subcolumns.** The JSON type documentation reads a path as a subcolumn (`Properties.rowCount`, "Reading JSON paths as sub-columns"). The alternative, `JSONExtract(toString(Properties), ...)`, would turn the whole object into text on every row in order to parse it again. The forms are those of `setupB.tweaked.idx`.
- **Term search over `Properties` (Q04, Q13):** on the text of the object, `toString(Properties)`.

## Changes against setupA

| Query | `setupA` | `prod.min` |
|---|---|---|
| Q04 | `match(Properties, '(?i)\\bInternal\\b')` | `match(toString(Properties), '(?i)\\bInternal\\b')` |
| Q13 | `JSONExtract(Properties, 'rowCount', 'Nullable(UInt64)')` | `Properties.rowCount::Nullable(UInt64)` |
| Q13 | parser (`extractGroups` + `if`) on `JSONExtractString(Properties, 'duration')` | `Properties.duration::Nullable(Int64)` |
| Q13 | `match(Properties, '(?i)\\bparquet\\b')` | `match(toString(Properties), '(?i)\\bparquet\\b')` |
| Q14 | `JSONExtract(Properties, 'compressedSize', 'Nullable(UInt64)')`; parser on `'downloadDuration'` | `Properties.compressedSize::Nullable(UInt64)`; `Properties.downloadDuration::Nullable(Int64)` |
| Q15 | parser on `'cpuTime'` | `Properties.cpuTime::Nullable(Int64)` |
| Q17 | `JSONExtract(l.Properties, 'rowCount', 'Nullable(UInt64)')` | `l.Properties.rowCount::Nullable(UInt64)` |
| Q18 | `JSONExtractString(l.Properties, 'format')`; `JSONExtract(l.Properties, 'rowCount', 'Nullable(UInt64)')` | `ifNull(l.Properties.format.:String, '')`; `l.Properties.rowCount::Nullable(UInt64)` |

- Each changed query has a comment at the top.
- Outside the comments, only the lines in the table differ. The other 13 queries are byte-identical, and no `JSONExtract`, `extractGroups` on `Properties` or `match(Properties, ...)` is left.
- The column types are unchanged: `RowCount`, `CompressedSize` `Nullable(UInt64)`; `DurationUs`, `CpuTimeUs` `Nullable(Int64)`; `Format` `String`.

## Semantics

Same as `setupA` (including its known deviations from ADX), with these differences:

- **Durations (Q13, Q14, Q15).** The integers were computed at ingestion with `setupA`'s regex and arithmetic (`ingest_17.sql`, `ingest_18.sql`): whole microseconds, the 7th fractional digit truncated. The values are therefore the same as those of `setupA`'s parser.
  - A missing field is NULL, as in `setupA`.
  - A value the ingestion couldn't parse would have stayed text; the cast would then fail the query instead of returning NULL.
- **Numbers (`::Nullable(UInt64)`).** A missing path is NULL, as with `JSONExtract`. A value of a type that can't be converted causes an error rather than a silent NULL (Dynamic type documentation, "Converting a Dynamic column to an ordinary column"), and a negative value would be converted where `JSONExtract` presumably returns NULL; no negative sizes or row counts are expected.
- **`format` (Q18).** `.:String` is the `String` subcolumn of the path: NULL for a missing path or another type, which `ifNull(..., '')` turns into the `''` that `JSONExtractString` returns.
- **Term searches over `Properties` (Q04, Q13).** `toString(Properties)` is the text of the stored object, not the text in the files:
  - The keys appear sorted and without spaces. This doesn't move the word boundaries of a whole-word search.
  - The durations appear as integers (`"duration":1234567`). This changes only terms made of digits, not `Internal` or `parquet`.
  - The URL lists appear as `{"array":[...]}`: the added word `array` and double instead of single quotes. The URLs are unchanged.
  - An empty `Properties` is `{}` instead of `''`; neither contains a word.
- **Q04's output.** `select *` returns `Properties` as `JSON`. An empty value comes back as `{}`, the lists and objects in the form above. The rows are to be compared by content.
