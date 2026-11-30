# setupB.tweaked

Combination of the fastest measured query versions from `setupB.fix`, `setupB.tweak` and `setupB.tweak.2`. setupA, setupB and setupC.tweaked use the same selection. Same table and schema as setupB.fix: `Properties` VARIANT (JSON), time fields parsed at query time, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. Only the query files differ; schema and ingestion are unchanged.

## Query sources

| Query | Source | Content |
|---|---|---|
| Q01 | setupB.tweak | `Level = 'Warning'` instead of `Collate(Level, '') = 'Warning'` |
| Q02, Q04, Q10 | setupB.tweak (= setupB.fix) | `has` regex without the `ILIKE` pre-filter of `.tweak.2` |
| Q03 | setupB.tweak | `ILIKE` instead of `lower()` / `collate(..., 'en-ci')` |
| Q05, Q06, Q09, Q12, Q16 | setupB.tweak (identical in all three variants) | -- |
| Q07 | setupB.fix | `startswith(Message, collate('exception', 'en-ci'))` (faster than `ILIKE` here) |
| Q08 | setupB.tweak | `Level` instead of `Collate(Level, '')` |
| Q11 | setupB.fix | two scans (faster than the single-scan rewrite of `.tweak`) |
| Q13 | setupB.tweak.2 without its `ILIKE` pre-filter | duration parsed without `regexp_replace` (tweak b of `.tweak.2`); filters as in setupB.tweak |
| Q14, Q15 | setupB.tweak.2 | duration parsed without `regexp_replace` (tweak b) |
| Q17, Q18, Q19 | setupB.tweak | `ILIKE`, VARIANT access after the join (Q17, Q18), fewer columns (Q19); without the CTE pre-filter of `.tweak.2` |

Byte-identical: Q01-Q06, Q08-Q10, Q12 and Q16-Q19 to setupB.tweak; Q07 and Q11 to setupB.fix; Q14 and Q15 to setupB.tweak.2. Q13 is new: setupB.tweak.2's Q13 with the line `and Properties::string ILIKE '%parquet%'` removed.

Selection: for each query, the version with the lowest latency summed over setupA, setupB and setupC: Q07 and Q11 from `.fix`, Q14 and Q15 from `.tweak.2` with tweak (b), the rest from `.tweak`. Q13 departs from this rule: it takes tweak (b), but not the `ILIKE` pre-filter (a), because (a) made Q01 and Q10 slower.

## Semantics

Same as setupB.fix, including its known deviations from the ADX originals (see `setupB.fix`). Every query except Q13 is byte-identical to a query of setupB.fix, setupB.tweak or setupB.tweak.2; Q13 combines two of their parts (tweak b from setupB.tweak.2 and the filters of setupB.tweak).

## Associated files

Same table as setupB -- the `.tweaked` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_10.sql` | setupB table: `Properties` as `VARIANT`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_10.sql` | fills it from the base table in time order, with `TRY_PARSE_JSON(properties)`; no field conversion |
