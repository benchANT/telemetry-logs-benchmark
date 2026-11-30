# setupA.tweaked.idx.pr.sel

The tuned query set with parallel replicas only for the queries that were faster with them.

## Change against setupA.tweaked.idx and setupA.tweaked.idx.pr

- **12 queries with parallel replicas:** Q01, Q06, Q07, Q08, Q09, Q11, Q13, Q14, Q15, Q17, Q18, Q19. Without their first line, they are byte-identical to setupA.tweaked.idx.pr, with the clause `SETTINGS enable_parallel_replicas = 1, max_parallel_replicas = 3, cluster_for_parallel_replicas = 'default'`.
- **7 queries without parallel replicas:** Q02, Q03, Q04, Q05, Q10, Q12, Q16. Without their first line, they are byte-identical to setupA.tweaked.idx.
- Each file has one comment line at the top that names its source.
- Table: `order_level_source_hour_message_idx_insert_by_time.logs` (`schema_14.sql`).

**Selection rule:** parallel replicas for a query if it was faster with them on 2 replicas × 6 cores *and* on 3 replicas × 4 cores.

## Semantics

The same as setupA.tweaked.idx. Parallel replicas change where the granules are read, not which rows match.
