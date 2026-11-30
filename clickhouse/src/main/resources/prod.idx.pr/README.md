# prod.idx.pr

`prod.idx` with parallel replicas: one query reads with all replicas of the service instead of one.

## Change against prod.idx

- Each query has one comment line at the top and, at the end of the outermost query before the final `;`, `SETTINGS enable_parallel_replicas = 1, max_parallel_replicas = 3, cluster_for_parallel_replicas = 'default'`. Q01 and Q02 have no `;`, so the clause is appended.
- Nothing else differs: without the comment line and the clause, each file is identical to its original in prod.idx.
- Table: `production_json_dataidx.logs` (`schema_18.sql`).

## The settings

From the ClickHouse documentation of parallel replicas and the settings reference:

- `enable_parallel_replicas = 1` switches the feature on (`2` would "Force the usage of parallel replica, will throw an exception if not used").
- `max_parallel_replicas = 3`: "Maximum number of replicas to use for the query execution on multiple replicas."
- `cluster_for_parallel_replicas`: "if you're using ClickHouse Cloud, use `default`."
- **How the work is distributed:**
  - "The coordinator is the one that creates the list of tasks that need to be executed"; a task is a set of granules.
  - Tasks go to replicas by "A hash of the part + set of granules", so "that the same tasks are assigned to the same replicas and can benefit from the cache"; idle replicas "steal" tasks.
- **Defaults that matter here** (not changed):
  - `parallel_replicas_for_queries_with_multiple_tables = 1` (beta): JOINs allowed;
  - `parallel_replicas_prefer_local_join = 1`;
  - `parallel_replicas_allow_in_with_subquery = 1`: "subquery for IN will be executed on every follower replica";
  - `parallel_replicas_index_analysis_only_on_coordinator = 1`: "Index analysis done only on replica-coordinator and skipped on other replicas".
- **Documented limitations:**
  - "Complexity layers like CTEs, subqueries, JOINs, non-flat query, etc. can have a negative impact on query performance" (Q11, Q15, Q17–Q19).
  - Small queries "might not yield a better performance time".
  - "High cardinality aggregation that needs to send much data can significantly slow down your queries."
  - "The filesystem cache varies from replica to replica".
- **Not documented:** the interplay with the direct read from text indexes, with skip indexes applied during the read (`use_skip_indexes_on_data_read`), and with the query condition cache.

## Semantics

The same as prod.idx. Parallel replicas change where the granules are read, not which rows match.
