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

# Snowflake binding

Database binding for [Snowflake](https://www.snowflake.com/), using the JDBC driver
`net.snowflake:snowflake-jdbc`.

## Build

From the repository root, build all modules with `mvn package`, or only this binding
with its dependencies:

```
mvn -pl com.benchant.telemetry-benchmark:snowflake-binding -am package -DskipTests
```

The module produces `snowflake/target/snowflake-binding-<version>.jar`. The query sets
and the schema/ingest files under `src/main/resources` are packaged into the jar.

## Configuration parameters

Connection parameters:

| Parameter | Description |
|---|---|
| `snowflake.account` | Account identifier; the JDBC URL is `jdbc:snowflake://<account>.snowflakecomputing.com/` (required) |
| `snowflake.user` | User name (required) |
| `snowflake.password` | Password; alternative to `snowflake.token` (one of both required) |
| `snowflake.token` | Programmatic access token; alternative to `snowflake.password` |
| `snowflake.database` | Database to connect to (required) |
| `snowflake.warehouse` | Warehouse to use (optional) |
| `snowflake.querytimeout` | Query timeout in seconds (optional) |
| `snowflake.usecache` | `true` to allow Snowflake's result cache; the default `false` disables it for the session (`alter session set USE_CACHED_RESULT = FALSE`) |

Benchmark parameters (see the top-level README for the workload mechanism):
`table` (default `usertable`), `analytics.queryid` (1-19), `analytics.searchprefix`
(query-set directory inside this module's `src/main/resources`), plus the usual YCSB
parameters `operationcount`, `threads`, `measurementtype`, `printqueryresults`, `debug`.

## Running

```
bin/ycsb.sh run snowflake \
  -threads 1 \
  -p operationcount=20 \
  -p workload=site.ycsb.workloads.AnalyticsQueryWorkload \
  -p analytics.queryid=1 \
  -p analytics.searchprefix=<query set directory> \
  -p snowflake.account=<account> \
  -p snowflake.user=<user> \
  -p snowflake.password=<password> \
  -p snowflake.database=<database> \
  -p snowflake.warehouse=<warehouse> \
  -p snowflake.usecache=false \
  -p measurementtype=raw \
  -p printqueryresults=true
```

Each benchmark query is tagged with a session query tag; after all client threads have
finished, the client reads `information_schema.query_history()` for the server-side
execution times and prints one `ServerSide-<query>-<n>clients,<start_ms>,<duration_ms>`
line per execution.

## Concurrency

The client is safe for concurrent execution under the benchmark's one-DB-instance-per-
client-thread model: all connection state (`myConnection`, the prepared-statement map,
`driverProps`, per-thread query counter and query tag) is instance state, never shared
between threads. The only shared mutable state — the active-thread counter and the
global query counter — is accessed only inside `synchronized (SnowflakeClient.class)`.
The metrics collection in `cleanup()` therefore runs while holding the class monitor,
but only after the last thread has finished, so no thread ever waits on it.

## Server-side metrics and cleanup

On startup (first client thread only), the client prints the server version and the
current database, schema, role and warehouse (`select current_version(), ...`), plus
the warehouse configuration (`show warehouses LIKE '<warehouse>'`) when a warehouse is
configured.

Every benchmark query is tagged via `alter session set query_tag =
'<queryid>---<threadcount> threads'`, so that the metrics can be attributed to exactly
one query id and thread count; the setup statements (`USE_CACHED_RESULT`, query tag)
stay untagged.

In `cleanup()`, each client unsets the query tag and closes its statements and
connection. When the last client thread finishes, the client collects the server-side
metrics once:

1. It waits 15 s for the statistics to appear, then polls
   `table(information_schema.query_history())` up to 10 times with increasing backoff
   (20 s x attempt), until it has as many rows as queries were executed.
2. The metrics query selects `query_tag`, `query_text`, `execution_status`,
   `total_elapsed_time` and `start_time` (as epoch milliseconds) for rows with the
   session query tag, `execution_status = 'SUCCESS'`, `query_type not like
   'ALTER_SESSION'`, `query_text not like '%ycsb-metrics%'` (this keeps the metrics
   query itself out of the result; the attempt number in its marker comment makes each
   retry a distinct query text, so the result cache cannot serve a stale result), and
   `start_time` not earlier than the client start, ordered by `start_time`.
3. Each row is printed to stderr as a `metric:` line, followed by the header
   `query, start_time, duration_ms` and one
   `ServerSide-<query>-<n>clients,<start_ms>,<total_elapsed_time>` line per execution,
   where `<query>` and `<n>` are parsed back out of the query tag. If fewer rows than
   executed queries are found, a warning with the expected and actual counts is printed.
