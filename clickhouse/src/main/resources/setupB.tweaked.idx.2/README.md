# setupB.tweaked.idx.2

setupB.tweaked.idx with the term search of Q13 in the form of Q04. Written for the table without a text index on `Properties` (`schema_16.sql`, `ingest_16.sql`, database `order_level_source_hour_message_idx_json_2_insert_by_time`), where `hasAnyTokens(lower(...))` is evaluated row by row. On the table with that index (`schema_15.sql`) the queries run as well, but no query uses the index.

## Changes against setupB.tweaked.idx

Only Q13 changes; the other 18 files are byte-identical to setupB.tweaked.idx.

| Query | setupB.tweaked.idx | setupB.tweaked.idx.2 |
|---|---|---|
| Q13 | `hasAnyTokens(lower(toString(Properties)), 'parquet')`: answered by the index on `lower(toString(Properties))` (direct read) where it exists, evaluated row by row otherwise | `hasTokenCaseInsensitive(toString(Properties), 'parquet')`, as in Q04: never uses a text index |

Against setupA.tweaked.idx, the changes are those of setupB.tweaked.idx (field access in Q13, Q14, Q15, Q17 and Q18; the text form in Q04), and the term search of Q13 differs only by `toString`.

## Semantics

As setupB.tweaked.idx. The term search of Q13 has the semantics of setupA.token.ci (see its README), as Q04 of this set and Q13 of setupA.tweaked.idx.
