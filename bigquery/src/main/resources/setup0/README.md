# setup0

GigaOm's BigQuery queries (`setup.Github`) adapted to the tables of this benchmark. The queries keep GigaOm's semantics, including their deviations from the ADX queries; `setupA` corrects them.

## Changes against `setup.Github`

| Query | Change |
|---|---|
| all | the table: `logs` instead of `gigaom-microsoftadx-2022.logs100tb.logs` (Q01–Q12, Q16, Q19; Q11 at two places, Q16 at three) or `gigaom-microsoftadx-2022.logs100tb.logs_c` (Q13, Q14, Q15, Q17, Q18). The dataset is not named: the client sets it as the default dataset (`bigquery.database`), so the same files run on any dataset with a table `logs` |
| Q13, Q14, Q15, Q17, Q18 | `PropertiesStruct` (GigaOm's helper column, filled from `Properties` after the load; an additional column is not allowed in this benchmark) replaced by the expressions GigaOm's `bootstrap.sql` uses to fill it, applied to `Properties` as `STRING` |

Replacements in detail (`<p>` is the table alias `l.` in Q17 and Q18, empty otherwise):

| GigaOm | setup0 |
|---|---|
| `PropertiesStruct.rowCount`, `PropertiesStruct.compressedSize` | `cast(json_extract_scalar(<p>Properties, '$.rowCount') as int64)`, the same with `$.compressedSize` |
| `PropertiesStruct.format` | `json_extract_scalar(<p>Properties, '$.format')` |
| `time_diff(PropertiesStruct.<f>, '00:00:00', microsecond)` for `<f>` = `duration`, `cpuTime`, `downloadDuration` | `(case when starts_with(v, '1.') then time_diff(cast(substr(v, 3, 15) as time), '00:00:00', microsecond) + 86400000000 else time_diff(cast(substr(v, 1, 15) as time), '00:00:00', microsecond) end)` with `v` = `json_extract_scalar(<p>Properties, '$.<f>')` |

The duration fields are only ever read as `time_diff(..., '00:00:00', microsecond)`. GigaOm's `bootstrap.sql` converts the text to seconds (a `1.` prefix adds one day, `substr(..., 15)` keeps 6 of the 7 fractional digits) and casts the result to `TIME`; setup0 uses the same conversion directly in microseconds, without the cast to `TIME`, which can't hold a duration of a day or more. All other parts of the queries, including GigaOm's arithmetic (for example the extra division by 10^6 in Q14), are unchanged.

## Tables

Runs on any table with the benchmark's eight columns, `Timestamp` as `TIMESTAMP` and the others, including `Properties`, as `STRING`: `basic.logs` (`schema_00.sql`, `ingest_00.sql`) and the tables derived from it.

## GigaOm's table design

The files in this folder set up GigaOm's table design: partitioned by hour on `Timestamp`, `CLUSTER BY ClientRequestId, Source, Level, Component`, `Properties` as `STRING` without GigaOm's helper column `PropertiesStruct`, in the dataset `gigaom`.

| File | Purpose |
|---|---|
| `bootstrap.sql` | GigaOm's table definition (reference), as DDL from their load command and load schema in `setup.Github` |
| `schema.sql` | creates the dataset `gigaom` (options as `basic`) and the table `gigaom.logs` with that definition |
| `ingest.sql` | fills it like `ingest_00.sql`, one `LOAD DATA` per day; no bad records allowed (GigaOm: up to 10,000) |

Deviations from GigaOm's setup: no `PropertiesStruct` and no second table `logs_c` (the queries compute the struct's fields, see above); no bad records allowed; location `europe-west3` instead of US; 1 TB instead of 100 TB.
