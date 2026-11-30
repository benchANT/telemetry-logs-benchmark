# setupA.tweaked

Combination of the fastest query versions from `setupA`, `setupA.token.ci` and `setupA.token.tweak`. Same table as setupA (`schema_00.sql`, database `basic`); only the query files differ, and the queries run on any table with these columns.

## Query sources

| Query | Source | Content |
|---|---|---|
| Q01, Q02, Q04, Q10 | setupA.token.ci | KQL `has` as `hasTokenCaseInsensitive(<col>, '<term>')` instead of `match(<col>, '(?i)\\b<term>\\b')` |
| Q03, Q05–Q09, Q12, Q16 | setupA (identical in all sets) | -- |
| Q11 | setupA.token.tweak | one pass over the 6-hour window instead of two |
| Q13 | setupA.token.tweak with the term search of setupA.token.ci | `quantilesExactLow(0.5, 0.9, 0.95)` and `hasTokenCaseInsensitive(Properties, 'parquet')` |
| Q14 | setupA (= setupA.token.ci) | two `JSONExtract` calls, not the JSON cast of setupA.token.tweak |
| Q15, Q17, Q18 | setupA.token.tweak with setupA's JSON access | one pass instead of two scans (Q15) or a self-join of two scans (Q17, Q18); `JSONExtract`/`JSONExtractString` instead of the cast to the JSON type |
| Q19 | setupA.token.tweak | one pass and no join |

Byte-identical: Q01, Q02, Q04 and Q10 to setupA.token.ci; Q03, Q05–Q09, Q12, Q14 and Q16 to setupA; Q11 and Q19 to setupA.token.tweak. New are Q13, Q15, Q17 and Q18, each with these changes against setupA.token.tweak:

- Q13: `hasAnyTokens(lower(Properties), 'parquet')` became `hasTokenCaseInsensitive(Properties, 'parquet')`.
- Q15: `CAST(Properties, 'JSON(cpuTime String)') as J` and `J.cpuTime` became `JSONExtractString(Properties, 'cpuTime')`, as in setupA.
- Q17: `CAST(if(IsCommand, '{}', Properties), 'JSON') as J` and `J.rowCount::Nullable(UInt64)` became `JSONExtract(if(IsCommand, '{}', Properties), 'rowCount', 'Nullable(UInt64)')`.
- Q18: the cast and `J.format`, `J.rowCount::Nullable(UInt64)` became `if(IsCommand, '{}', Properties) as P`, `JSONExtractString(P, 'format')` and `JSONExtract(P, 'rowCount', 'Nullable(UInt64)')`.
- The comments describing the cast were removed or shortened accordingly.

For each query, the version with the lowest latency on `basic` was taken.

## Semantics

Same as setupA. The arguments for each change are in the README of its source set: `setupA.token`, `setupA.token.ci` and `setupA.token.tweak` (Q11, Q13, Q15, Q17, Q18, Q19). With `JSONExtract` and `JSONExtractString`, the JSON access of Q15, Q17 and Q18 is that of setupA again. In Q17 and Q18, command rows parse `'{}'` instead of their `Properties`: their `Rows` is NULL, which `sum` ignores (Q17), and their pairs are not collected (`groupArrayIf(..., not IsCommand)`, Q18).

According to the ClickHouse documentation, `hasTokenCaseInsensitive` always runs as a full scan, even on text-indexed columns. For tables with a text index, `setupA.tweaked.idx` uses a form the index can answer.
