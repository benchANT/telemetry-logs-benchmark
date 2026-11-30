# setupA.tweaked.idx

`setupA.tweaked` for tables with a text index on `lower(Message)` (`schema_13.sql`, `schema_14.sql`). The term search of Q01, Q02 and Q10 takes the form the index can answer, and Q11 the form that is faster on tables with the hour in the ordering key. Only the query files differ; the queries run on any table with these columns. Without the index, the token form of Q01, Q02 and Q10 is evaluated row by row.

## Query sources

| Query | Source | Content |
|---|---|---|
| Q01, Q02, Q10 | setupA.token | KQL `has` as `hasAnyTokens(lower(Message), '<term>')`, answered from the text index without reading `Message` (direct read) |
| Q11 | setupA | two passes over the 6-hour window, not the one-pass version of setupA.tweaked |
| Q04 | setupA.tweaked (= setupA.token.ci) | `hasTokenCaseInsensitive(<col>, 'internal')` on 7 columns; doesn't use the index |
| Q13 | setupA.tweaked | `quantilesExactLow(0.5, 0.9, 0.95)` and `hasTokenCaseInsensitive(Properties, 'parquet')`; `Properties` has no index |
| Q14 | setupA.tweaked (= setupA) | two `JSONExtract` calls |
| Q15, Q17, Q18 | setupA.tweaked | one pass instead of two scans (Q15) or a self-join of two scans (Q17, Q18), with `JSONExtract`/`JSONExtractString` |
| Q19 | setupA.tweaked (= setupA.token.tweak) | one pass and no join |
| Q03, Q05–Q09, Q12, Q16 | setupA (identical in all sets) | -- |

All 19 files are byte-identical to files of existing sets: Q01, Q02 and Q10 to setupA.token (and setupA.token.tweak); Q11 to setupA (and setupA.token, setupA.token.ci); all others to setupA.tweaked.

For each query, the version with the lowest latency on the table `order_level_source_hour_message_idx_insert_by_time` (ordering key `(Level, Source, hour)` with the text index) was taken.

## Semantics

Same as setupA. The arguments for each form are in the README of its source set: setupA.token, setupA.token.ci and setupA.tweaked. The index is defined on the expression `lower(Message)` without a preprocessor, so `hasAnyTokens(lower(Message), ...)` has the same semantics with and without the index: the index answers it exactly (direct read) or is not used.
