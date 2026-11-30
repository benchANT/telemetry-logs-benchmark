# setupA.tweaked.2.nosearch

`setupA.tweaked.2` without the `SEARCH` function: Q02 uses the regular expression of `setupA` again. Meant for measurements with BI Engine, which doesn't accelerate "queries that use search and vector search functions"; with this set, Q02 can be compared with and without BI Engine. Meant for `cluster_level_source_timestamp_idx_clientrequestid_noop` (`schema_11.sql`).

## Changes against `setupA.tweaked.2`

| Query | `setupA.tweaked.2` | `setupA.tweaked.2.nosearch` |
|---|---|---|
| Q02 | `and search(Message, 'safeArrayRankMismatch')` | `and regexp_contains(Message, r"(?i)\bsafeArrayRankMismatch\b")` |

`query02` is byte-identical to `setupA/query02`; all other files are byte-identical to `setupA.tweaked.2`. No other query of `setupA.tweaked.2` uses `SEARCH`.

## Semantics

Q02 is `setupA`'s version, the reference for `has` (`(?i)\b<term>\b`, see `setupA`); the delimiter differences of the `SEARCH` version against `has` are documented in `setupA.search`. Both versions return the same result. Everything else as `setupA.tweaked.2`.
