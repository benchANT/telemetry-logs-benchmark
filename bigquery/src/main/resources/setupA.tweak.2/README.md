# setupA.tweak.2

`setupA.tweak` plus three small SQL-level tweaks (a-c) and one change for reproducible results (d). They are kept apart from `setupA.tweak` because most of them touch queries that already carry a large rewrite there (one pass in Q15, Q17-Q19); measured side by side, the two sets separate the effect of the small tweaks from that of the large rewrites. Meant for the same tables as `setupA.tweak`.

## Changes against `setupA.tweak`

| Query | Change |
|---|---|
| Q07 | (b) `starts_with(lower(substr(Message, 1, 9)), 'exception')`; (c) trailing `.*` dropped from both `regexp_extract` patterns: `(?s)^Exception=(.*?);.*?Message=.*?;` and `(?s)^Exception=.*?;.*?Message=(.*?);` |
| Q13 | (a) `json_extract_scalar(Properties, '$.duration')` once per row as `DurationText` in an inner subquery, the CASE on `DurationText`; (b) prefix test on `substr(Message, 1, 24)` |
| Q14 | (a) `compressedSize` (cast) and the `downloadDuration` text extracted in a subquery, the duration text once per row instead of twice inside the CASE |
| Q15 | (a) `cpuTime` text once per row as `CpuTimeText` in the innermost subquery; (b) prefix test on `substr(Message, 1, 24)`; (d) `safe_divide(sum(CpuTimeUs), count(CpuTimeUs)) / 1000000` instead of `avg(CpuTimeUs) / 1000000`, with a comment at the expression |
| Q17, Q18 | (b) prefix tests on `substr(Message, 1, 18)` (`$$ingestioncommand`) and `substr(Message, 1, 24)` (`ingestioncompletionevent`), in `IsCommand` and in the filter; (c) trailing `.*` dropped: `(?s)^\$\$IngestionCommand table=(.*?) ` |
| Q19 | (b) prefix tests on `substr(Message, 1, 22)` (`downloading file path:`) and `substr(Message, 1, 24)`; (c) leading `.*?` dropped: `(?s)path:(.*)` |

All other queries (Q01-Q06, Q08-Q12, Q16) are byte-identical to `setupA.tweak`. Every changed query has a comment at the top naming its tweaks. The prefix lengths equal the lengths of the literals (9, 18, 22, 24 characters). Not changed: Q03's `strpos(lower(Message), 'ponse') > 0` (an infix search, the whole message has to be lower-cased).

## Semantics

Same as `setupA.tweak`. Why each tweak keeps the result:

- **(a) Extract once.** The subquery computes the same `json_extract_scalar` value that the CASE used twice; the CASE, the casts and the filters are unchanged and see the same rows. If BigQuery already evaluates the repeated expression once (not documented), the tweak has no effect.
- **(b) Lower-case only the prefix.** `starts_with(lower(Message), p)` with an ASCII prefix p of n characters holds exactly when the first n characters of `Message` lower-case to p, character by character (`substr` counts characters for `STRING`). `lower()` maps characters one by one, so `lower(substr(Message, 1, n))` gives the same first characters. Cases where a character maps to more than one character (with Unicode's full mapping, `İ` → `i` + U+0307) or depends on its context (Greek final sigma) produce a non-ASCII character at that position in both forms, so both fail. Which case mapping BigQuery uses (full or simple) doesn't matter here (unlike Q03 of `setupA.tweak`).
- **(c) Redundant regex parts.** A trailing `.*` (with `(?s)`) matches any rest of the message and so never makes a match fail or changes what the capturing group captures; the requirement that the whole structure is present (`;` after `Message=` in Q07, the space after the table name in Q17/Q18) stays. In Q19, `regexp_extract` returns the capturing group of the leftmost match: with `(?s).*?path:(.*)` the match starts at position 1 and the lazy `.*?` stops at the first `path:`; with `(?s)path:(.*)` the leftmost match starts at the first `path:`; in both, the group is everything after the first `path:`, and NULL without `path:`.
- **(d) Average as sum / count** (Q15). Not a performance tweak: it replaces one aggregate with two, for reproducible results. `avg` returns FLOAT64, and Q15's averages varied in the last digit between executions, presumably because partial results are added in floating point in a varying order (not documented). `CpuTimeUs` is INT64, so `sum` is exact and independent of the order, and the single division gives the same, once-rounded value in every execution. `count(CpuTimeUs)` counts the non-NULL values that `avg` averages; `safe_divide` returns NULL for a group without CPU times (count 0), as `avg` does, instead of failing. No overflow at these magnitudes.
