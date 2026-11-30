<!--
Copyright (c) 2012 - 2016 YCSB contributors.
Copyright (c) 2026, benchANT GmbH.

Licensed under the Apache License, Version 2.0 (the "License"); you
may not use this file except in compliance with the License. You
may obtain a copy of the License at

http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or
implied. See the License for the specific language governing
permissions and limitations under the License. See accompanying
LICENSE file.
-->

# ClickHouse binding

Database binding for [ClickHouse](https://clickhouse.com/), using the ClickHouse
Java client v2 (`com.clickhouse:client-v2`) over HTTP.

## Build

From the repository root, build all modules with `mvn package`, or only this binding
with its dependencies:

```
mvn -pl com.benchant.telemetry-benchmark:clickhouse-binding -am package -DskipTests
```

The module produces `clickhouse/target/clickhouse-binding-<version>.jar`. The query sets
and the schema/ingest files under `src/main/resources` are packaged into the jar.

## Query sets

All query sets live under `src/main/resources/<set>/` as `query01`-`query19` plus a
`README.md` that describes the set. Overview:

| Query set | Origin and what changed | Details |
|---|---|---|
| [`setupA`](src/main/resources/setupA/README.md) | Base port, semantically equivalent to the ADX queries of the original benchmark; `Properties` as `String` | [README](src/main/resources/setupA/README.md) |
| `setupA.token` (+ `.pre`, `.ci`, `.tweak`) | `setupA` with KQL `has` as `hasAnyTokens` instead of a regex; variants of the term search | [README](src/main/resources/setupA.token/README.md) |
| `setupA.tweaked` (+ `.idx`, `.parse`, `.noparse`, `.pr`, `.pr.sel`) | Fastest measured version per query; `.idx` for the table with the text index; `.parse`/`.noparse` measure the duration-parsing cost; `.pr`/`.pr.sel` with parallel replicas | [README](src/main/resources/setupA.tweaked/README.md) |
| `setupA.pr` (+ `.auto`) | `setupA` on the plain table with parallel replicas (explicit / automatic mode) | [README](src/main/resources/setupA.pr/README.md) |
| `setupB.tweaked.idx` (+ `.2`, `.parse`, `.noparse`) | `Properties` as `JSON` with the text index; `.2` changes one query | [README](src/main/resources/setupB.tweaked.idx/README.md) |
| [`prod.min`](src/main/resources/prod.min/README.md) (+ `.noidx`) | `setupA` changed only as far as the JSON type requires; `.noidx` runs with all data-skipping indexes off | [README](src/main/resources/prod.min/README.md) |
| [`prod.idx`](src/main/resources/prod.idx/README.md) (+ `.noidx`, `.pr`) | `prod.min` rewritten so that the queries can use the indexes (5 term searches, 9 prefix filters, 1 substring search); `.noidx` with indexes off, `.pr` with parallel replicas. `prod.min` runs the plain queries on the indexed tables, `prod.idx` the rewrite that uses the indexes | [README](src/main/resources/prod.idx/README.md) |

## Schema and ingest files

`src/main/resources` holds table definitions and loads as **pairs**: `schema_NN.sql`
creates a database and its `logs` table, `ingest_NN.sql` loads the data. `ingest_00.sql`
is the base load from S3 (one `INSERT` per day; `<data-url>`: see the file); the other ingests copy
from the base table (`INSERT ... SELECT`), the `*_insert_by_time` tables ordered by
`Timestamp`. All tables are partitioned by day
(`toYYYYMMDD(Timestamp)`) with `Timestamp DateTime64(7)`. Compact overview:

| Schema | Table | Ordering key | Indexes | `Properties` |
|---|---|---|---|---|
| `schema_00` | `basic.logs` | none | no | String |
| `schema_01` | `basic_insert_by_time.logs` | none (loaded in time order) | no | String |
| `schema_02`–`04` | `order_{hour,level,source}_insert_by_time.logs` | hour / Level / Source | no | String |
| `schema_05`/`06` | `order_{level_source,source_level}_insert_by_time.logs` | (Level, Source) / (Source, Level) | no | String |
| `schema_07`–`10` | `order_..._insert_shuffled.logs` | (Level, Source) / (Level, Source, hour) / (Level, hour, Source) / (hour, Level, Source); rows of each day loaded in pseudo-random order | no | String |
| `schema_11`/`12` | `order_{level_source_hour,source_level_hour}_insert_by_time.logs` | (Level, Source, hour) / (Source, Level, hour) | no | String |
| `schema_13`/`14` | `..._message_idx_insert_by_time.logs` | as 12 / 11 | text index on `lower(Message)` | String |
| `schema_15`/`16` | `..._message_idx_json[_2]_insert_by_time.logs` | as 11 | `lower(Message)` (+ `lower(toString(Properties))` only in 15) | JSON |
| `schema_17` | `production_json_idx.logs` | none | text index on all 7 text columns, added after load (part 2 of the file) | JSON |
| `schema_18` | `production_json_dataidx.logs` | none | minmax on `Timestamp`, set on `Source` and `Level`, Bloom filter on `ClientRequestId`, text indexes on `lower(Message)` and `lower(toString(Properties))`; added after load | JSON |

## Configuration parameters

| Parameter | Description |
|---|---|
| `clickhouse.endpoint` | HTTP endpoint, e.g. `https://<host>:8443` (required) |
| `clickhouse.user` | User name (required) |
| `clickhouse.password` | Password (required) |
| `clickhouse.database` | Database to query (required; also filters the metrics query) |
| `clickhouse.maxConnections` | Connection pool size (default `200`) |
| `clickhouse.timeout` | Query execution timeout in seconds (default `3`); the socket timeout is set to twice this value |
| `clickhouse.useQueryConditionCache` | `true`/`false` to set the server setting `use_query_condition_cache` for all queries of the client; unset = server default |
| `clickhouse.progressHeadersIntervalMs` | Interval of the server's `X-ClickHouse-Progress` HTTP headers in ms (default `60000`); `0` turns them off. They keep the HTTP connection busy during long queries so it is not dropped |

Benchmark parameters (see the top-level README): `table`, `analytics.queryid`,
`analytics.searchprefix`, plus the usual `operationcount`, `threads`, `measurementtype`,
`printqueryresults`, `debug`. The client sets no retries (`maxRetries=0`), so a failed
request never runs the query twice.

## Running

```
bin/ycsb.sh run clickhouse \
  -threads 1 \
  -p operationcount=20 \
  -p workload=site.ycsb.workloads.AnalyticsQueryWorkload \
  -p analytics.queryid=1 \
  -p analytics.searchprefix=<query set directory> \
  -p clickhouse.endpoint=<https-endpoint> \
  -p clickhouse.user=<user> \
  -p clickhouse.password=<password> \
  -p clickhouse.database=<database> \
  -p clickhouse.maxConnections=15 \
  -p clickhouse.timeout=600 \
  -p clickhouse.useQueryConditionCache=true \
  -p measurementtype=raw \
  -p printqueryresults=true
```

## Concurrency

The client is safe for concurrent execution under the benchmark's one-DB-instance-per-
client-thread model. The shared `Client` (client-v2) is thread-safe and is built once by
the first thread inside `synchronized (ClickhouseClient.class)`. The shared mutable
state — `activeThreads`, `initTimestamp`, `globalQueryCount`, `doDebug` — is only touched
inside that monitor. Per-thread state (query settings with the log comment, byte-buffer
allocator, query counter) is instance state.

## Server-side metrics and cleanup

At init, the first thread prints the server version (`SELECT version()`), the cluster
shape (active compute nodes, cores and memory per replica from `system.clusters` and
`system.asynchronous_metrics`) and the client init timestamp. Every query carries a
`log_comment` JSON label `{ "run": "<initTimestamp>", "query": "<queryid>", "clients": "<threads>" }`.

In `cleanup()`, when the last thread finishes, the client collects server-side metrics:
after a 15 s wait it polls `clusterAllReplicas('default', system.query_log)` (up to 10
times, 20 s x attempt backoff) for `type = 'QueryFinish'` rows in the client's database
whose `log_comment` carries the run's init timestamp, ordered by
`query_start_time_microseconds`. Each row is printed as a `metric:` line plus one
`ServerSide-<query>-<n>clients,<start_time_us>,<duration_ms>` line per execution
(`query_duration_ms` from the server). The metrics query itself is not labeled, so it is
not counted. Finally the shared client is closed.
