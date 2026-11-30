# setupA.pr.auto

`setupA`, the base query set on the plain table `basic`, with ClickHouse's automatic mode for parallel replicas: ClickHouse decides per query, from statistics it collects, whether to read with all replicas or with one. The automatic mode is one switch that needs no knowledge of the queries.

## Change against setupA

- Each query has one comment line at the top. At the end of the outermost query, before the final `;`, it has this clause on a line of its own:

  ```sql
  SETTINGS enable_parallel_replicas = 1, automatic_parallel_replicas_mode = 1, parallel_replicas_local_plan = 1, max_parallel_replicas = 3, cluster_for_parallel_replicas = 'default'
  ```

  Q01 and Q02 have no `;`, so the clause is appended.
- Nothing else differs: without the comment line and the clause, each file is byte-identical to its original in setupA, and to setupA.pr without its line and clause.
- Table: `basic.logs` (`schema_00.sql`).

## The settings

From the ClickHouse documentation of the `automatic_parallel_*` session settings:

- **`automatic_parallel_replicas_mode`** (`UInt64`, default `0`): "Enable automatic switching to execution with parallel replicas based on collected statistics." Values: "0 - disabled, 1 - enabled, 2 - only statistics collection is enabled (switching to execution with parallel replicas is disabled)."
- **Prerequisites:** "Requires `enable_parallel_replicas = 1`, `parallel_replicas_local_plan = 1` and providing `cluster_for_parallel_replicas`." `max_parallel_replicas = 3` is not mentioned there; it is set as in the other sets with parallel replicas.
- **Related settings, left at their defaults:**
  - `automatic_parallel_replicas_min_bytes_per_replica` (1,048,576): the bytes to read per replica, "estimated based on the collected statistics", below which parallel replicas are not used.
  - `automatic_parallel_replicas_max_duplicated_read_ratio` (0.5): a query whose coordinated read is less than half of what it reads "keeps running on one node".
  - `automatic_parallel_replicas_statistics_drift_ratio` (1.5): statistics are collected again when the rows selected by the index analysis differ too much.
  - `automatic_parallel_replicas_remember_boundary` (1): a repeated query whose statistics decline parallel replicas is decided without building the parallel plan.
  - `automatic_parallel_replicas_undecided_retry_after_executions` (10).
  - `parallel_replicas_min_number_of_rows_per_replica` is "Ignored when `automatic_parallel_replicas_mode` is enabled".
- **Not documented:** the cost model itself. On the query condition cache, the documentation says only that "pruning that only the replicas do while reading (for example by their own query condition caches) is not seen" by the statistics.

## Semantics

The same as setupA. Parallel replicas change where the granules are read, not which rows match.
