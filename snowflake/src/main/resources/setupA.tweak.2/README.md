# setupA.tweak.2

`setupA.tweak` plus three further SQL-level tweaks (a-c), created on 2026-10-23 to be benchmarked against setupA.tweak. Same table and schema as setupA.fix and setupA.tweak: `Properties` VARCHAR + query-time `PARSE_JSON`, clustered by `(DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`. Only the query files differ; schema and ingestion are unchanged.

## Changes vs setupA.tweak (10 queries)

| Query | Change |
|---|---|
| Q01, Q02, Q10 | (a) `Message ILIKE '%<term>%'` added before the `has` regex |
| Q04 | (a) each of the seven regexes guarded as `(<col> ILIKE '%Internal%' and regexp_like(<col>, ...))` |
| Q13 | (a) `Properties ILIKE '%parquet%'` added before the regex; (b) duration parsed without `regexp_replace`, via a new `DurationString` column (`JProperties:duration::string`) |
| Q14 | (b) `downloadDuration` parsed without `regexp_replace` |
| Q15 | (b) `cpuTime` parsed without `regexp_replace`; the `Parsed` CTE now converts `cpuTime` explicitly with `::string` |
| Q17, Q18 | (c) `Data` CTE also filters on `Message ILIKE '$$ingestioncommand%' or Message ILIKE 'ingestioncompletionevent%'` |
| Q19 | (c) `Data` CTE also filters on `Message ILIKE 'downloading file path:%' or Message ILIKE 'ingestioncompletionevent%'` |

Queries 03, 05, 06, 07, 08, 09, 11, 12, 16 are byte-identical to setupA.tweak.

Tweak (b) replaces the two-branch `CASE` with two `regexp_replace(x, '^1\\.(.*)', '\\1', 1, 1, 'm')` calls by

```sql
timediff(microsecond, to_time('00:00:00'), to_time(iff(startswith(x, '1.'), substr(x, 3), x))) / 1000000
  + iff(startswith(x, '1.'), 24*3600, 0)
```

## Semantics

Same as setupA.tweak, and so as setupA.fix, including its known deviations from the ADX originals (see `setupA.fix/README.md`). Why each tweak keeps the result:

- (a) Every value matching `.*\b<term>\b.*` (flags `is`) contains `<term>` regardless of case, so the `ILIKE` filter can't remove a matching row, provided `ILIKE` and the regex `i` flag treat letter case the same way. Checked on 2026-10-26 on the setupA table: the pre-filter drops none of the regex matches in Q01, Q02, Q04, Q10 and Q13 (see `snowflake/LABOUR_REPORT.md`, section "2026-10-26 (evening): read-only checks through the SQL API").
- (b) For values without a line break, both expressions strip a leading `1.` and add one day, and leave other values unchanged; the `m` flag of `regexp_replace` only matters for values with line breaks. The format check of 2026-10-23 (`snowflake/LABOUR_REPORT.md`, appendix A.5) found only `[1.]HH:MM:SS[.fffffff]` values in the queries' scope. NULL stays NULL. `::string` makes the VARIANT-to-string conversion explicit that the original expression did implicitly.
- (c) Every consumer of the `Data` CTE filters on one of the prefixes anyway, so the added filter removes only rows that no consumer uses.

## Caveats

- (a) Snowflake doesn't guarantee the evaluation order of predicates; whether the `ILIKE` filter runs before the regex is up to the optimizer.
- (c) saves work only if Snowflake doesn't already push the consumers' filters into the shared CTE.
- Q13 references the aliases `JProperties` and `DurationString` in the same SELECT list. Per the Snowflake docs, such an expression can be evaluated more than once.

## Associated files

Same as setupA.fix -- the `.tweak.2` set only replaces the query files.

| File | Purpose |
|---|---|
| `schema_08.sql` | VARCHAR Properties schema, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_08.sql` | Loads data with raw JSON strings in VARCHAR Properties |

## Benchmark result

Case 18 (2026-10-23, one run; latency = mean of iterations 11-20 of 20): 27,214.8 ms total, +0.6% vs setupA.tweak (two-run average, 27,063.7 ms) and -8.0% vs setupA.fix (Case 11, 29,580.7 ms). Tweak (a) makes Q01 17% slower, (b) makes Q13 16% faster, (c) has no effect. Per-query values and analysis: `snowflake/LABOUR_REPORT.md`, section "2026-10-23: Benchmark of the `.tweak.2` sets".
