# prod.min.noidx

`prod.min` with all data-skipping indexes switched off. Companion set: `prod.idx.noidx`.

It runs on the table `production_json_dataidx.logs` (`schema_18.sql`) without using its six indexes. The table is then the plain layout (day partitions, no ordering key, file order) plus `Properties` as `JSON`, which separates the effect of the indexes from that of the `JSON` type.

## Change against prod.min

- Each query has one comment line at the top and `SETTINGS use_skip_indexes = 0` at the end of the outermost query, before the final `;`. Q01 and Q02 have no `;`, so the clause is appended.
- Nothing else differs.

## The setting

- `use_skip_indexes` turns the use of data-skipping indexes during query execution on (1, the default) or off (0) (ClickHouse session settings). This covers the six indexes of the table, the text indexes included.
- The ClickHouse documentation of text indexes uses it as the example of a query in which the index isn't read: "independently of whether the index is read (e.g. `SETTINGS use_skip_indexes = 0`)".
- The partition pruning through the partition key (`toYYYYMMDD(Timestamp)`) is not a data-skipping index and stays, as on `basic`.
- The query condition cache stays on.

## Semantics

The same as prod.min. The setting changes how the rows are found, not which rows match.
