# setupA.token.pre

`setupA.token` with a substring search as a pre-filter in front of each token search, for a comparison of the term-search forms. It changes only the cost per message, not the result.

## Changes against setupA.token

Each `hasAnyTokens(lower(<col>), '<term>')` became `(positionCaseInsensitive(<col>, '<term>') > 0 AND hasAnyTokens(lower(<col>), '<term>'))`:

| Query | Column(s) | Term |
|---|---|---|
| Q01 | `Message` | `enabled` |
| Q02 | `Message` | `safearrayrankmismatch` |
| Q04 | `Source`, `Node`, `Level`, `Component`, `ClientRequestId`, `Message`, `Properties` (each with its own pre-filter) | `internal` |
| Q10 | `Message` | `downloaded` |
| Q13 | `Properties` | `parquet` |

All other queries are identical to setupA.token.

## Semantics

Unchanged: every value that contains the term as a token also contains it as a substring (the terms consist of ASCII letters, and `positionCaseInsensitive` ignores ASCII case), so the pre-filter removes no matching row.

Whether the pre-filter saves work depends on ClickHouse evaluating the second condition only for rows that pass the first. The setting `short_circuit_function_evaluation` (default `enable`) does this for `and`, but, according to the documentation, only for functions "that are suitable for it (can throw an exception or computationally heavy)"; whether `hasAnyTokens` and `lower` count as such is not stated. ClickHouse may also reorder conditions when moving them to `PREWHERE` (`allow_reorder_prewhere_conditions`, default on).
