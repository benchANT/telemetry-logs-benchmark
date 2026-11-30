# setupA.tweaked.idx.parse

Test set for the cost of the duration parsing. It holds only `query13`, `query14` and `query15`, the three queries that parse a duration, and runs on the table `order_level_source_hour_message_idx_insert_by_time` (`schema_14.sql`), together with setupA.tweaked.idx and setupA.tweaked.idx.noparse.

## The queries

Each query is the query of setupA.tweaked.idx with the same filter, the same field reads from `Properties` and the same parsing of the duration. Instead of its aggregation, it computes one global aggregate:

- `max(...)` of the field values and of the parsed duration keeps them in use, so that the reads and the parsing are not dropped;
- `count()` and `countIf(<duration> is not null)` show how many rows reach the parse and how many of them have a duration.

| Query | Filter (unchanged) | Fields read | Duration | Aggregation left out |
|---|---|---|---|---|
| Q13 | 6 hours, prefix on `Message`, 12 sources, `parquet` | `rowCount` | `duration` | `group by Source`, `quantilesExactLow` |
| Q14 | 1 hour, `Component = 'DOWNLOADER'` | `compressedSize` | `downloadDuration` | `group by Source`, division, top 10 |
| Q15 | 5 days, one source, prefix on `Message` | — | `cpuTime` | 5-minute bins per `Node`, window functions, top 10 nodes |

The grouping columns (`Source` in Q13 and Q14, `Node` in Q15) are not read either. The results differ from those of setupA by design.

## Use

| Comparison | Shows |
|---|---|
| setupA.tweaked.idx − setupA.tweaked.idx.parse | the aggregation, including the read of the grouping columns |
| setupA.tweaked.idx.parse − setupA.tweaked.idx.noparse | the parsing of the duration (regular expression and arithmetic) |

setupA.tweaked.idx.noparse still extracts the duration text from `Properties`. The second difference is therefore what a duration stored as a number inside `Properties` could save at most; a separate numeric column would also save the extraction.
