# setupA.tweaked

The final query set of the query rewrites: for each query, the fastest measured version from `setupA.search.N`, `setupA.tweak` and `setupA.tweak.2`. Meant for the table with the search index on `ClientRequestId` without tokenizer, `cluster_level_source_timestamp_idx_clientrequestid_noop` (`schema_11.sql`).

## Query sources

| Query | Source | Content |
|---|---|---|
| Q01, Q02, Q04-Q06, Q08-Q14, Q16 | `setupA.search.N` | Q02 with `SEARCH`, all others as `setupA` |
| Q03 | `setupA.tweak` | `starts_with(lower(Source), 'im')` as four case-sensitive prefixes, so that the clustering on `Source` prunes |
| Q07 | `setupA.tweak.2` | prefix test on `lower(substr(Message, 1, 9))`, trailing `.*` of both patterns dropped |
| Q15 | `setupA.search.N` with change (d) of `setupA.tweak.2` | the original two-scan structure; the average as `safe_divide(sum(CpuTimeUs), count(CpuTimeUs)) / 1000000` instead of `avg(CpuTimeUs) / 1000000`, with a comment: reproducible results |
| Q17, Q18, Q19 | `setupA.tweak` | one pass over the window and no join |

Byte-identical: Q01, Q02, Q04-Q06, Q08-Q14, Q16 to `setupA.search.N`; Q03, Q17, Q18, Q19 to `setupA.tweak`; Q07 to `setupA.tweak.2`. Q15 differs from `setupA.search.N/query15` only in the average expression and its comment.

Not taken: Q10 with `SEARCH` (no clear gain; the regex keeps fewer deviations from KQL `has`), Q13 with (a) and (b) (the prefix on `substr` makes the filter ineligible for the search index), Q14 with (a) (no gain), Q15 in one pass (slower), Q17-Q19 with (b) and (c) (no gain on top of the one pass). Q04: every form with `SEARCH` was slower; it keeps the regex.

## Semantics

Same as the source sets: `setupA` (all queries), `setupA.search` (Q02's `SEARCH`), `setupA.tweak` (Q03, Q17, Q18, Q19, including the deviation of Q17/Q18: `rowCount` extracted for all completion rows with an ID), `setupA.tweak.2` (Q07's tweaks (b) and (c), Q15's (d)).
