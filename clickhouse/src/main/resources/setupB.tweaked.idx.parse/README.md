# setupB.tweaked.idx.parse

setupA.tweaked.idx.parse for `Properties` as JSON. It holds only `query13`, `query14` and `query15` and runs on the JSON table with the index on `Properties` (`schema_15.sql`, database `order_level_source_hour_message_idx_json_insert_by_time`), together with setupB.tweaked.idx and setupB.tweaked.idx.noparse. Q13's term search needs that index (direct read), as in setupB.tweaked.idx.

## The queries

Each query is the query of setupB.tweaked.idx with the same filter, the same field reads (subcolumns of `Properties`) and the same parsing of the duration, with one global aggregate instead of its aggregation, as in setupA.tweaked.idx.parse (table of the left-out aggregations in its README). The duration text comes from the subcolumn of the `String` type, `ifNull(Properties.<path>.:String, '')`, instead of `JSONExtractString`. The results differ from those of setupB.tweaked.idx by design.

## Use

| Comparison | Shows |
|---|---|
| setupB.tweaked.idx − setupB.tweaked.idx.parse | the aggregation, including the read of the grouping columns |
| setupB.tweaked.idx.parse − setupB.tweaked.idx.noparse | the parsing of the duration (regular expression and arithmetic) |
| setupB.tweaked.idx.noparse − setupA.tweaked.idx.noparse | reading the fields as subcolumns instead of extracting them from the text (different tables; Q13 also differs in its term search) |
