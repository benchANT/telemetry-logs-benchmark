# setupA.search.N

The faster form per query from `setupA` and the `setupA.search` variants: `setupA` with one query changed, Q02's term search uses `SEARCH` instead of the regex. Only `query02` differs from `setupA`. Meant for tables with a search index on `Message` (`schema_10.sql`).

## Choice per query

| Query | Form in `setupA.search.N` | Reason |
|---|---|---|
| Q01 | regex (as `setupA`) | faster than `SEARCH`, with the same slot time |
| Q02 | `search(Message, 'safeArrayRankMismatch')` | faster than the regex, with less slot time |
| Q04 | regex (as `setupA`) | faster than all `SEARCH` variants (`setupA.search` to `setupA.search.5`) |
| Q10 | regex (as `setupA`) | equal within the spread; one query fewer with different term-search semantics |
| Q13 | regex (as `setupA`) | equal |
| Q05 | unchanged | `ClientRequestId in (...)` uses the index as written |
| all others | unchanged | no rewrite applies |

## Semantics

As `setupA`, except for Q02's term search, which follows `setupA.search` ("`has` with `SEARCH` and `LOG_ANALYZER`": delimiters `#`, `^`, `~`, backtick missing; URL-encoded sequences and `_` are delimiters; ASCII-only lower-casing). All other term searches (Q01, Q04, Q10, Q13) keep the `\b` regex. Q02 returns the same count with both forms (not compared row by row).
