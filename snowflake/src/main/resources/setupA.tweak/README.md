# setupA.tweak

`setupA.fix` with SQL-level performance tweaks that keep its semantics. Same table and schema as setupA.fix: `Properties` VARCHAR + query-time `PARSE_JSON`, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. Only the query files differ from setupA.fix; schema and ingestion are unchanged.

Rebuilt on 2026-10-23 from the current setupA.fix: the corrections of the 2026-10-23 review are included, and two earlier tweaks that changed results were withdrawn (see below).

## Changes vs setupA.fix (10 queries)

| Query | Change |
|---|---|
| Q01 | `Collate(Level, '') = 'Warning'` -> `Level = 'Warning'`. The column has no collation, so `''` changes nothing; the plain column predicate may allow pruning on the `level` cluster key (not verified) |
| Q03 | `startswith(Source, collate('im', 'en-ci'))` -> `Source ILIKE 'im%'`; `contains(lower(Message), 'ponse')` -> `Message ILIKE '%ponse%'` |
| Q07 | `startswith(Message, collate('exception', 'en-ci'))` -> `Message ILIKE 'exception%'` |
| Q08 | `Collate(Level, '')` -> `Level` in SELECT and GROUP BY. Values identical; the output column is named `LEVEL` instead of `COLLATE(LEVEL, '')` |
| Q11 | Single scan: one grouped pass `LN(Level, Node, count(*) as cnt)` over the 6h window replaces the two scans; the top-10 error nodes are derived from it with `sum(cnt)` over the `Level = 'Error'` rows |
| Q13 | Duration expression computed once as `DurationSeconds` in the subquery instead of inline in each of the three `percentile_disc` aggregates; `startswith(lower(Message), 'ingestioncompletionevent')` -> `Message ILIKE 'ingestioncompletionevent%'` |
| Q15 | New `Parsed` CTE passing only `PARSE_JSON(Properties):cpuTime` (as `cpuTimeString`) on to `MyEvents`, which computes the cpuTime expression once as `CpuSeconds` instead of once per aggregate; `startswith(lower(Message), ...)` -> `Message ILIKE '...%'` |
| Q17 | `PARSE_JSON` moved after the join, so only the joined completion rows are parsed instead of every row of the 3-day window; `startswith(lower(...), ...)` -> `ILIKE` (x2) |
| Q18 | Same as Q17 |
| Q19 | `Data` CTE selects `Message, ClientRequestId` instead of `*` (no branch uses another column); `startswith(lower(...), ...)` -> `ILIKE` (x2) |

Queries 02, 04, 05, 06, 09, 10, 12, 14, 16 are byte-identical to setupA.fix.

Q05 (point lookup on `ClientRequestId`, the slowest query) has no SQL-level fix: `ClientRequestId` is not in the cluster key and the table has no search optimization. Speeding it up needs a DDL change (`ADD SEARCH OPTIMIZATION ON EQUALITY(ClientRequestId)` or a cluster key containing `ClientRequestId`), which is out of scope for `.tweak`.

## Semantics

Same as setupA.fix, including its known deviations from the ADX originals (see `setupA.fix/README.md`). Notes on the tweaks:

- `ILIKE` replaces the case-insensitive predicates of setupA.fix (`startswith`/`contains` on `lower(...)`, `collate(..., 'en-ci')`). None of the literals contains `%` or `_`, so no character acts as a wildcard. Checked on 2026-10-26 on the setupA table, within each query's filters: `ILIKE` and `lower()`/`'en-ci'` agree on every row (0 disagreements in all seven checks; see `snowflake/LABOUR_REPORT.md`, section "2026-10-26 (evening): read-only checks through the SQL API").
- Q08: only the output column name changes (output shape; out of scope, as in setupA.fix).
- Q11: same rows and counts. If the 10th and 11th error nodes have the same count, which one is selected is arbitrary in both versions, as in ADX.
- Q13, Q15, Q17, Q18: the expressions are moved, not changed.

## Withdrawn tweaks (2026-10-23)

- `.*` removed from the `REGEXP_LIKE` patterns (Q01, Q02, Q04, Q10, Q13): `REGEXP_LIKE` matches the whole value (implicitly anchored at both ends), so the shortened patterns only matched values consisting of the term alone. Restored to the setupA.fix patterns.
- Q07 `(.*?);` captures: Snowflake regexes have no non-greedy quantifiers, so these captured up to the last `;`. Replaced by setupA.fix's `([^;]*);`.

## Caveats

- Whether the Q11, Q13, Q15, Q17 and Q18 rewrites save work depends on how Snowflake plans them (CTE inlining or materialization, common subexpressions); check with `EXPLAIN` and benchmark runs.

## Associated files

Same as setupA.fix -- the `.tweak` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_08.sql` | VARCHAR Properties schema, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_08.sql` | Loads data with raw JSON strings in VARCHAR Properties |

## Benchmark result

Case 15 (2026-10-23, two runs; latency = mean of iterations 11-20 of 20): 27,132.6 and 26,994.8 ms total, average 27,063.7 ms, -8.5% vs setupA.fix (Case 11, 29,580.7 ms) and -7.1% vs setupA (Case 08 average, 29,140.8 ms). Per-query values and analysis: `snowflake/LABOUR_REPORT.md`, section "2026-10-23: Benchmark of the `.tweak` sets".
