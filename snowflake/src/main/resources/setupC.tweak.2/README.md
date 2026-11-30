# setupC.tweak.2

`setupC.tweak` plus two further SQL-level tweaks (a, c). Same table and schema as setupC.fix and setupC.tweak: `Properties` VARIANT (JSON) with `duration`/`cpuTime`/`downloadDuration` converted to integer microseconds at ingestion time, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. Only the query files differ; schema and ingestion are unchanged. This is a port of `setupA.tweak.2`; tweak (b) of setupA/B.tweak.2 (duration parsing) doesn't apply, because setupC reads the durations as integers.

## Changes vs setupC.tweak (8 queries)

| Query | Change |
|---|---|
| Q01, Q02, Q10 | (a) `Message ILIKE '%<term>%'` added before the `has` regex |
| Q04 | (a) each of the seven regexes guarded as `(<col> ILIKE '%Internal%' and regexp_like(<col>, ...))`, with `Properties::string` for the VARIANT column |
| Q13 | (a) `Properties::string ILIKE '%parquet%'` added before the regex |
| Q17, Q18 | (c) `Data` CTE also filters on `Message ILIKE '$$ingestioncommand%' or Message ILIKE 'ingestioncompletionevent%'` |
| Q19 | (c) `Data` CTE also filters on `Message ILIKE 'downloading file path:%' or Message ILIKE 'ingestioncompletionevent%'` |

Queries 03, 05, 06, 07, 08, 09, 11, 12, 14, 15, 16 are byte-identical to setupC.tweak.

## Semantics

Same as setupC.tweak, and so as setupC.fix, including its known deviations from the ADX originals (see `setupC.fix`). Why each tweak keeps the result:

- (a) Every value matching `.*\b<term>\b.*` (flags `is`) contains `<term>` regardless of case, so the `ILIKE` filter can't remove a matching row, provided `ILIKE` and the regex `i` flag treat letter case the same way. Checked on the setupA table, which holds the same rows: the pre-filter drops none of the regex matches in Q01, Q02, Q04, Q10 and Q13.
- (c) Every consumer of the `Data` CTE filters on one of the prefixes anyway, so the added filter removes only rows that no consumer uses.

## Caveats

- (a) Snowflake doesn't guarantee the evaluation order of predicates; whether the `ILIKE` filter runs before the regex is up to the optimizer.
- (c) saves work only if Snowflake doesn't already push the consumers' filters into the shared CTE.

## Associated files

Same table as setupC -- the `.tweak.2` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_11.sql` | setupC table: `Properties` as `VARIANT`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_11.sql` | fills it from the base table in time order, with `TRY_PARSE_JSON` and the conversion of the time strings to integer microseconds (`OBJECT_INSERT` with `update_flag=true`, `COALESCE` fallback) |
