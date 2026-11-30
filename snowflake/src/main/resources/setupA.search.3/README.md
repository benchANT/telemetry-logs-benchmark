# setupA.search.3

`setupA.search` with single-pass versions of Q15, Q17, Q18 and Q19. Same table design as setupA.search: `Properties` VARCHAR + query-time `PARSE_JSON`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`; the set runs on the search-optimized clone of the setupA table (`schema_14.sql`).

## Changes vs setupA.search (4 queries)

In setupA.search, each of the four queries builds an intermediate result in a CTE and uses it twice. Q15 uses `MyEvents` for the top nodes and for the final aggregation. Q17 and Q18 join two filtered uses of `Data` on `ClientRequestId`. Q19 joins `Downloading` and `IngestionCompletion` on the extracted path. Whether Snowflake evaluates a CTE used twice once or twice isn't documented. The versions here read the table once and use no CTE, no self-join and no `IN (subquery)`. Filters, extraction expressions and output columns are those of setupA.search; all other files are byte-identical to setupA.search.

| Query | setupA.search | setupA.search.3 |
|---|---|---|
| Q15 | `TopNodesByCPU` (max per `Node`, top 10) + `Node in (select Node from TopNodesByCPU)` | one grouping per (`time_bin`, `Node`) with `avg` and `max`; `max(...) over (partition by Node)` gives the node maximum; `dense_rank() over (order by NodeMaxCPU desc nulls last, Node desc nulls last) <= 10` |
| Q17 | `Data2` (distinct table, request) joined with the completion rows of `Data` | one scan of command and completion rows; per request (window over `ClientRequestId`) the sum of `rowCount` of its completions and their number; distinct (request, table) of the command rows of requests with completions; sum per table |
| Q18 | as Q17, grouped by `Format` and table | one scan; grouping per (request, command or completion, table, `Format`); `array_agg(table) over (partition by ClientRequestId)` attaches the request's distinct tables to its completion groups; `lateral flatten` expands them; sum per (`Format`, table) |
| Q19 | join of downloads and completions on `Path` with different `ClientRequestId` | no join: per path, downloads x completions minus the pairs of the same request (sum over the requests of downloads x completions); summed over the paths |

## Why the results are the same

- **Q15.** Per node, the maximum of the bin maxima is the node's maximum. Each node has its own (`NodeMaxCPU`, `Node`) pair, so `dense_rank` numbers the nodes in the order of `TopNodesByCPU` (`MaxCPU desc nulls last, Node desc nulls last`), and rank <= 10 keeps the same 10 nodes as `limit 10`. A NULL `Node` takes part in the ranking as in `TopNodesByCPU`, but `NULL in (...)` is never true, so its rows are removed at the end (`Node is not null`). The averages are computed over the same rows.
- **Q17.** In the join, every completion row of a request counts once for each distinct table of that request. The sum per table is therefore the sum, over the requests with that table, of the request's completion `rowCount`s. Requests without completions or without commands don't contribute, as in the inner join. A NULL `ClientRequestId` never joins, so those rows are filtered out in the scan. A table name the regex can't extract is NULL in both versions and forms its own group (`distinct` treats NULLs as equal). Command rows parse `'{}'` instead of their `Properties`, as `Data2` never reads them, so their `rowCount` is NULL and doesn't count.
- **Q18.** The same as Q17, per (`Format`, table). The grouping per request and `Format` keeps a group even if all its `rowCount`s are NULL, so (`Format`, table) groups with a NULL sum stay, as in the join. `array_agg` omits NULL values (Snowflake docs), so the completion groups (table NULL) don't enter the arrays, and a table name that couldn't be extracted is carried as `' '` and turned back into NULL after `flatten`. The captured name `[^ ]*` can't contain a space. `flatten` without `OUTER` omits the rows whose array is empty (Snowflake docs), so completions of requests without commands drop out, as in the inner join.
- **Q19.** Per path, the join forms all download x completion pairs; the filter `<>` removes the pairs of the same request and, since a comparison with NULL is never true, all pairs with a NULL `ClientRequestId`. A NULL path never joins. The scan therefore drops NULL requests and NULL paths, and the count is the sum over the paths of `Downloads * Completions - SameRequestPairs`. `coalesce(..., 0)` gives 0 for empty input, as `count(*)` does; `sum` would give NULL.

## Remaining differences

- Q17, Q18: the `Properties` of all completion rows of the window with a `ClientRequestId` are parsed, not only those of requests with a command. An invalid JSON document or a non-integer `rowCount` among them would make the query fail. On this data set, neither occurs: Q15 parses the `Properties` of every completion row of `IMAGINEFIRST0` in a five-day window that contains Q17's and Q18's three days, and every `rowCount` in this scope is an integer (see `setupA.fix`).
- Q19: `count(*)` returns NUMBER(18,0), the sum NUMBER(38,0); the value is the same.
- Q15: rows with the same `time_bin` are returned in no defined order, as in setupA.search.

## Associated files

Only the query files differ from setupA.search.

| File | Purpose |
|---|---|
| `schema_08.sql`, `ingest_08.sql` | setupA table: `Properties` as `VARCHAR`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))`, filled from the base table in time order |
| `schema_14.sql` | zero-copy clone of the setupA table, with `EQUALITY(ClientRequestId)` and `FULL_TEXT` on the seven text columns (the table this set runs on) |
