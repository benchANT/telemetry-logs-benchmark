# prod.idx.noidx

`prod.idx` with all data-skipping indexes switched off. Companion set and the setting: see the README of `prod.min.noidx`.

## Change against prod.idx

- Each query has one comment line at the top and `SETTINGS use_skip_indexes = 0` at the end of the outermost query, before the final `;`. Q01 and Q02 have no `;`, so the clause is appended.
- Nothing else differs.
- Table: `production_json_dataidx.logs` (`schema_18.sql`).

## What changes without the indexes

- **Term searches** (`hasAnyTokens(lower(...), ...)` in Q01, Q02, Q04, Q10 and Q13) and **Q03's `like`** are no longer answered from the text indexes (direct read). Without the index, the token functions "fall back to slow brute-force scans", i.e. they tokenize the column row by row. The result "does not depend on whether the index is read directly" (ClickHouse documentation of text indexes).
- **Prefix filters** `startsWith(lower(Message), ...)`: no hint from the index.
- **`=`, `IN` and time windows:** no granule skipping by the `set`, `bloom_filter` and `minmax` indexes. Only the day partitions prune.
- **Query condition cache:** stays on.

## Semantics

The same as prod.idx.
