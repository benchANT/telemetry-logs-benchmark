# setupB.tweaked.idx.noparse

setupA.tweaked.idx.noparse for `Properties` as JSON. It holds only `query13`, `query14` and `query15` and runs on the JSON table with the index on `Properties` (`schema_15.sql`, database `order_level_source_hour_message_idx_json_insert_by_time`), together with setupB.tweaked.idx and setupB.tweaked.idx.parse.

## The queries

As setupB.tweaked.idx.parse: each query keeps the filter and the field reads of setupB.tweaked.idx and computes one global aggregate. The duration text is read from its subcolumn, `ifNull(Properties.<path>.:String, '')`, but not parsed; `max(length(DurationText))` keeps it in use, and `countIf(DurationText != '')` counts the rows with a duration. The results differ from those of setupB.tweaked.idx by design.

## Use

setupB.tweaked.idx.parse − setupB.tweaked.idx.noparse = the parsing of the duration; setupB.tweaked.idx.noparse − setupA.tweaked.idx.noparse = reading the fields as subcolumns instead of extracting them from the text. See the README of setupB.tweaked.idx.parse.
