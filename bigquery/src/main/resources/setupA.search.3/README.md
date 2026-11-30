# setupA.search.3

`setupA.search` with Q04 mixed: `SEARCH` on the two columns with a search index in `schema_10.sql` (`ClientRequestId`, `Message`), `setupA`'s regex on the other five. Only `query04` differs from `setupA.search`.

## Change against `setupA.search`

| Query | `setupA.search` | `setupA.search.3` |
|---|---|---|
| Q04 | seven `search(<col>, 'Internal')`, joined with `or` | `regexp_contains(<col>, r"(?i)\bInternal\b")` on `Source`, `Node`, `Level`, `Component`, `Properties`; `search(<col>, 'Internal')` on `ClientRequestId`, `Message`; joined with `or` |

## Semantics

The term search differs by column: `SEARCH` with `LOG_ANALYZER` on `ClientRequestId` and `Message` (deviations from KQL `has` as in `setupA.search`), the `\b` regex on the other five (deviations as in `setupA`, "`has` with `\b`"). Both forms return the same 24 rows in Q04's window, so no row in the window is affected by the difference. NULL columns: as in `setupA` and `setupA.search`, a NULL column can't make a row pass.
