# setupA.pr

`setupA`, the base query set on the plain table `basic`, with parallel replicas: one query reads with all replicas of the service instead of one.

## Change against setupA

- Each query has one comment line at the top. At the end of the outermost query, before the final `;`, it has `SETTINGS enable_parallel_replicas = 1, max_parallel_replicas = 3, cluster_for_parallel_replicas = 'default'`, on a line of its own. Q01 and Q02 have no `;`, so the clause is appended.
- `max_parallel_replicas = 3` caps the number of replicas: on 3 replicas a query uses all three, on 2 replicas both, and on 1 replica the setting changes nothing.
- Nothing else differs: without the comment line and the clause, each file is byte-identical to its original in setupA.
- Table: `basic.logs` (`schema_00.sql`, `ingest_00.sql`; no ordering key, no index).

## The settings

As in `prod.idx.pr` (see its README): `enable_parallel_replicas = 1` switches the feature on, `max_parallel_replicas` is the maximum number of replicas a query uses, and on ClickHouse Cloud `cluster_for_parallel_replicas` is `default` (ClickHouse documentation of parallel replicas).

## Semantics

The same as setupA. Parallel replicas change where the granules are read, not which rows match.
