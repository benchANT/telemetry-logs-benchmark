# setupA

The Edelbyte query set: the KQL queries of the original benchmark (directory `GigaOm` of
Microsoft's TelemetryLogsGeneratorAndBenchmark repository), run unchanged; only line breaks and
indentation differ in some queries. They are the semantic reference for the query sets of the
other systems.

## Tables

| File | Content |
|---|---|
| `schema_01.kql` | database `declared_shredding`, table `Logs`: `Timestamp` as `datetime`; `Source`, `Node`, `Level`, `Component`, `ClientRequestId`, `Message` as `string`; `Properties` as `dynamic` with a declared shredding schema (fixed types, durations as `timespan`); all data kept and held in the hot cache |
| `ingest_01.sh` | load with 133 `.ingest` commands, each over one or more hours of a day |
| `schema_04.kql` | database `automatic_shredding`: as `schema_01.kql`, without a declared shredding schema (`Properties` is shredded automatically) |
| `ingest_04.sh` | as `ingest_01.sh`, into `automatic_shredding` |
| `rows_per_hour_1TB.csv` | rows per hour of the 1 TB data set; the loader uses them to group the hours into commands |
