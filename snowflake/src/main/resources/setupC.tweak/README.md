# setupC.tweak

`setupC.fix` with SQL-level performance tweaks that keep its semantics. Same table and schema as setupC.fix: `Properties` VARIANT (JSON) with `duration`/`cpuTime`/`downloadDuration` converted to integer microseconds at ingestion time, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. Only the query files differ from setupC.fix; schema and ingestion are unchanged.

Two earlier tweaks that changed results were withdrawn (see below). This is a port of `setupA.tweak`, adapted to the VARIANT column and the integer microseconds: Q13 and Q15 keep setupC.fix's `::int` values and apply `/ 1000000` exactly where setupC.fix does.

## Changes vs setupC.fix (10 queries)

| Query | Change |
|---|---|
| Q01 | `Collate(Level, '') = 'Warning'` -> `Level = 'Warning'`. The column has no collation, so `''` changes nothing; the plain column predicate may allow pruning on the `level` cluster key (not verified) |
| Q03 | `startswith(Source, collate('im', 'en-ci'))` -> `Source ILIKE 'im%'`; `contains(lower(Message), 'ponse')` -> `Message ILIKE '%ponse%'` |
| Q07 | `startswith(Message, collate('exception', 'en-ci'))` -> `Message ILIKE 'exception%'` |
| Q08 | `Collate(Level, '')` -> `Level` in SELECT and GROUP BY. Values identical; the output column is named `LEVEL` instead of `COLLATE(LEVEL, '')` |
| Q11 | Single scan: one grouped pass `LN(Level, Node, count(*) as cnt)` over the 6h window replaces the two scans; the top-10 error nodes are derived from it with `sum(cnt)` over the `Level = 'Error'` rows |
| Q13 | `JProperties:duration::int` computed once as `DurationMicros` in the subquery instead of inline in each of the three `percentile_disc` aggregates (`/ 1000000` stays outside the percentiles); `startswith(lower(Message), 'ingestioncompletionevent')` -> `Message ILIKE 'ingestioncompletionevent%'` |
| Q15 | `MyEvents` extracts `Properties:cpuTime::int` once as `cpuTimeMicros` instead of the cast appearing in both aggregates; `avg(cpuTimeMicros) / 1000000` as in setupC.fix; `startswith(lower(Message), ...)` -> `Message ILIKE '...%'`. No `Parsed`/`MyEvents` split as in setupA/B.tweak, since setupC has no per-row duration parsing to stage |
| Q17 | Same subquery structure as setupA.tweak (`l.Properties as P` after the join); since `Properties` is already VARIANT, there is no `PARSE_JSON` to move, so little effect is expected from this part. `startswith(lower(...), ...)` -> `ILIKE` (x2) |
| Q18 | Same as Q17 |
| Q19 | `Data` CTE selects `Message, ClientRequestId` instead of `*` (no branch uses another column); `startswith(lower(...), ...)` -> `ILIKE` (x2) |

Queries 02, 04, 05, 06, 09, 10, 12, 14, 16 are byte-identical to setupC.fix.

Q05 (point lookup on `ClientRequestId`, the slowest query) has no SQL-level fix: `ClientRequestId` is not in the cluster key and the table has no search optimization. Speeding it up needs a DDL change (`ADD SEARCH OPTIMIZATION ON EQUALITY(ClientRequestId)` or a cluster key containing `ClientRequestId`), which is out of scope for `.tweak`.

## Semantics

Same as setupC.fix, including its known deviations from the ADX originals (see `setupC.fix`). Notes on the tweaks:

- `ILIKE` replaces the case-insensitive predicates of setupC.fix (`startswith`/`contains` on `lower(...)`, `collate(..., 'en-ci')`). None of the literals contains `%` or `_`, so no character acts as a wildcard. Checked on the setupA table, which holds the same rows, within each query's filters: `ILIKE` and `lower()`/`'en-ci'` agree on every row (0 disagreements in all seven checks).
- Q08: only the output column name changes (output shape; out of scope, as in setupC.fix).
- Q11: same rows and counts. If the 10th and 11th error nodes have the same count, which one is selected is arbitrary in both versions, as in ADX.
- Q13, Q15, Q17, Q18: the expressions are moved, not changed.

## Withdrawn tweaks

- `.*` removed from the `REGEXP_LIKE` patterns (Q01, Q02, Q04, Q10, Q13): `REGEXP_LIKE` matches the whole value (implicitly anchored at both ends), so the shortened patterns only matched values consisting of the term alone. Restored to the setupC.fix patterns.
- Q07 `(.*?);` captures: Snowflake regexes have no non-greedy quantifiers, so these captured up to the last `;`. Replaced by setupC.fix's `([^;]*);`.

## Caveats

- Whether the Q11, Q13, Q15, Q17 and Q18 rewrites save work depends on how Snowflake plans them (CTE inlining or materialization, common subexpressions); check with `EXPLAIN` and benchmark runs.

## Associated files

Same table as setupC -- the `.tweak` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_11.sql` | setupC table: `Properties` as `VARIANT`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_11.sql` | fills it from the base table in time order, with `TRY_PARSE_JSON` and the conversion of the time strings to integer microseconds (`OBJECT_INSERT` with `update_flag=true`, `COALESCE` fallback) |
