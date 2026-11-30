# setup.Github

GigaOm's BigQuery files as published in Microsoft's repository TelemetryLogsGeneratorAndBenchmark (folder `GigaOm`, latest commit `288546eb`, 2022-08-23), for reference. **Do not modify these files.** They don't run on the tables of this benchmark; `setup0` holds GigaOm's queries adapted to them.

| File here | Upstream file |
|---|---|
| `query01.sql` ... `query19.sql` | `GigaOm/queries/bigquery/query01.sql` ... `query19.sql` |
| `bootstrap.sql` | `GigaOm/bigquery-ddl.sql` |
| `logs.json` | `GigaOm/logs.json` (load schema, referenced by `bootstrap.sql`) |
| `logs-struct.json` | `GigaOm/logs-struct.json` (schema with `PropertiesStruct`, referenced by `bootstrap.sql`) |

The queries read two tables: Q13, Q14, Q15, Q17 and Q18 read `gigaom-microsoftadx-2022.logs100tb.logs_c` with the helper column `PropertiesStruct`, all others `gigaom-microsoftadx-2022.logs100tb.logs`.
