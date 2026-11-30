# setupA.search.2

`setupA.search` with Q04's term search as one `SEARCH` over the seven text columns instead of seven `search` calls joined with `or`. Only `query04` differs from `setupA.search`.

## Change against `setupA.search`

| Query | `setupA.search` | `setupA.search.2` |
|---|---|---|
| Q04 | `search(Source, 'Internal') or search(Node, 'Internal') or ... or search(Properties, 'Internal')` (seven calls) | `search((Source, Node, Level, Component, ClientRequestId, Message, Properties), 'Internal')` |

## Semantics

BigQuery's `SEARCH` reference: a list of columns is a valid `data_to_search` (example `SEARCH((breakfast, dinner), 'soup')`); "Each `STRING` field in a compound data type is individually searched for terms", and "If at least one field in `data_to_search` includes all search terms produced by `search_query`, `SEARCH` returns `TRUE`". `'Internal'` is a single token, so the call is TRUE exactly when one of the seven columns contains it, as the `or` of seven calls is. NULLs: "If at least one `STRING` field is `NULL`, `SEARCH` returns `NULL`", otherwise `FALSE`; in `where`, NULL and FALSE both drop the row, as with the `or` chain. Hence the same rows as `setupA.search`; the deviations from ADX are those of `setupA.search`.
