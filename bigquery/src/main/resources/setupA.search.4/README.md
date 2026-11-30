# setupA.search.4

A variant of Q04 for analysis: `SEARCH` on `ClientRequestId` only, `setupA`'s regex on the other six text columns. Together with `setupA.search.5` (`SEARCH` on `Message` only), it separates which column makes `SEARCH` expensive in Q04. Only `query04` differs from `setupA.search`; the set is meant for Q04 only.

## Change against `setupA.search`

| Query | `setupA.search` | `setupA.search.4` |
|---|---|---|
| Q04 | seven `search(<col>, 'Internal')`, joined with `or` | `search(ClientRequestId, 'Internal')`; `regexp_contains(<col>, r"(?i)\bInternal\b")` on `Source`, `Node`, `Level`, `Component`, `Message`, `Properties`; joined with `or` |

## Semantics

Mixed, as `setupA.search.3`: `SEARCH` with `LOG_ANALYZER` on `ClientRequestId` (deviations from KQL `has` as in `setupA.search`), the `\b` regex on the other columns (as in `setupA`). Both forms return the same 24 rows in Q04's window.
