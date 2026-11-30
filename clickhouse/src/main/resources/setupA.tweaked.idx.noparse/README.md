# setupA.tweaked.idx.noparse

Test set for the cost of the duration parsing. It holds only `query13`, `query14` and `query15` and runs on the table `order_level_source_hour_message_idx_insert_by_time` (`schema_14.sql`), together with setupA.tweaked.idx and setupA.tweaked.idx.parse.

## The queries

As setupA.tweaked.idx.parse: each query keeps the filter and the field reads of setupA.tweaked.idx and computes one global aggregate instead of its aggregation (table in the README of setupA.tweaked.idx.parse). The duration text is extracted from `Properties` with `JSONExtractString` but not parsed:

- `max(...)` of the field values and `max(length(DurationText))` keep them in use, so that the reads are not dropped;
- `count()` and `countIf(DurationText != '')` show how many rows reach the extraction and how many of them have a duration.

The results differ from those of setupA by design.

## Use

setupA.tweaked.idx.parse − setupA.tweaked.idx.noparse = the parsing of the duration (regular expression and arithmetic); see the README of setupA.tweaked.idx.parse.
