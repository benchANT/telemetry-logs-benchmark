# setupA.search.2

`setupA.search` with Q01 and Q13 back on the word-boundary regular expressions of `setupA.tweaked`, for tables with search optimization. `SEARCH` stays in Q02, Q04 and Q10. The set runs on the search-optimized clone of the setupA table (`schema_14.sql`: `EQUALITY(ClientRequestId)` + `FULL_TEXT` on the seven text columns).

## Changes vs setupA.search (2 queries)

Regex patterns are shown as the regex itself; in the SQL files, backslashes are doubled inside the string literals.

| Query | setupA.search | setupA.search.2 (= setupA.tweaked) |
|---|---|---|
| Q01 | `search(Message, 'enabled')` | `regexp_like(Message, '.*\benabled\b.*', 'is')` |
| Q13 | `search(Properties, 'parquet')` | `regexp_like(Properties, '.*\bparquet\b.*', 'is')` |

All other queries are byte-identical to setupA.search; Q01 and Q13 are byte-identical to setupA.tweaked.

## Why these two

Per the Snowflake documentation, the `FULL_TEXT` access path only serves `SEARCH`; regular expressions could only use a `SUBSTRING` access path, which the clone doesn't have. On the search-optimized clone, the access path made `SEARCH` slower in Q01 and Q13: Q01 skipped no micro-partition, and Q13 skipped too few to make up for the lookup. With the regular expression, the two queries don't use the access path. Q02, Q04 and Q10 keep `SEARCH`: Q04 uses the access path, and Q02 and Q10 were clearly faster with `SEARCH` than with the regular expression already on the table without search optimization.

## Semantics

Same as setupA.search, apart from Q01 and Q13, which use the word-boundary regular expression of setupA.fix and setupA.tweaked again. In general the two forms differ where the term touches `_` (the `\b` regex treats `_` as part of a word, `SEARCH` and KQL `has` split there; see `setupA.search`). On our data, they select the same rows.

## Associated files

Only the query files differ from setupA.search.

| File | Purpose |
|---|---|
| `schema_08.sql`, `ingest_08.sql` | setupA table: `Properties` as `VARCHAR`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`, filled from the base table in time order |
| `schema_14.sql` | zero-copy clone of the setupA table, with `EQUALITY(ClientRequestId)` and `FULL_TEXT` on the seven text columns (the table this set runs on) |
