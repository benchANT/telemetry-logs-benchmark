# setupA.tweaked.idx.pr

`setupA.tweaked.idx`, the tuned query set, with parallel replicas: one query reads with all replicas of the service instead of one.

## Change against setupA.tweaked.idx

- Each query has one comment line at the top and, at the end of the outermost query before the final `;`, `SETTINGS enable_parallel_replicas = 1, max_parallel_replicas = 3, cluster_for_parallel_replicas = 'default'`. Q01 and Q02 have no `;`, so the clause is appended.
- `max_parallel_replicas = 3` caps the number of replicas: on 2 replicas a query uses both, on 3 replicas all three, and on 1 replica the setting changes nothing.
- Nothing else differs: without the comment line and the clause, each file is byte-identical to its original in setupA.tweaked.idx.
- Table: `order_level_source_hour_message_idx_insert_by_time.logs` (`schema_14.sql`).

## The settings

As in `prod.idx.pr` (see its README).

## Semantics

The same as setupA.tweaked.idx. Parallel replicas change where the granules are read, not which rows match.
