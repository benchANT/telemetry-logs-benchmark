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

## Query sets

All query sets live under `src/main/resources/<set>/` as `query01`\-`query19` plus a  
`README.md` with the full change log. Overview:

| Query set | Origin and what changed | Details |
| --- | --- | --- |
| [`setup.Github`](src/main/resources/setup.Github/) | Upstream origin: GigaOm's published Snowflake benchmark — original queries (`queryNN.sql`) and DDL (`bootstrap.sql`, still with `<placeholders>`); unmodified reference, not runnable as-is | — |
| [`setup0`](src/main/resources/setup0/README.md) | GigaOm's baseline (queries from `setup.Github`), adapted to read `Properties:field` directly. **Reference only — do not modify.** It targets GigaOm's own table design (database `gigaom`, `CLUSTER BY (Timestamp, Level, Source, Node, Component)`), so it **cannot be run with any of this module's** `**schema_*.sql**`**/**`**ingest_*.sql**` **files**, which create the evaluation tables | [README](src/main/resources/setup0/README.md) |
| [`setupA`](src/main/resources/setupA/README.md) | Base port of the ADX golden queries; `Properties` as VARCHAR with query-time `PARSE_JSON`, durations parsed at query time | [README](src/main/resources/setupA/README.md) |
| `setupA.fix` | `setupA` + semantic corrections vs ADX (14 queries: whole-term search, case handling, regex anchoring, NULL ordering, aggregates) | [README](src/main/resources/setupA.fix/README.md) |
| `setupA.fix.2` | `.fix` + general duration parser (Q13–Q15) and anchored KQL `parse` (Q07, Q17, Q18) | [README](src/main/resources/setupA.fix.2/README.md) |
| `setupA.tweak`, `setupA.tweak.2` | `.fix` + SQL-level performance tweaks keeping its semantics; `.tweak.2` adds three more tweaks | [`.tweak`](src/main/resources/setupA.tweak/README.md), [`.tweak.2`](src/main/resources/setupA.tweak.2/README.md) |
| `setupA.tweaked` | Fastest measured version of each query from `.fix`/`.tweak`/`.tweak.2` | [README](src/main/resources/setupA.tweaked/README.md) |
| `setupA.search` | `.tweaked` with the five KQL `has` filters as `SEARCH`, for tables with search optimization | [README](src/main/resources/setupA.search/README.md) |
| `setupA.search.2`–`.4` | Variants of `.search`: Q01/Q13 back on regex; single-pass rewrites of Q15/Q17/Q18/Q19 (`.4` = only Q19) | [`.2`](src/main/resources/setupA.search.2/README.md), [`.3`](src/main/resources/setupA.search.3/README.md), [`.4`](src/main/resources/setupA.search.4/README.md) |
| `setupB` family (`.fix`, `.tweak`, `.tweak.2`, `.tweaked`, `.search`) | Same structure and changes as the [`setupA`](#query-sets) family, but `Properties` as VARIANT — no query-time `PARSE_JSON` | [README](src/main/resources/setupB/README.md) |
| `setupC` family (`.fix`, `.tweak`, `.tweak.2`, `.tweaked`, `.search`) | As `setupB`, plus durations (`duration`, `cpuTime`, `downloadDuration`) converted to integer microseconds at ingestion | [README](src/main/resources/setupC/README.md) |
| [`setupD`](src/main/resources/setupD/README.md) | Experimental work in progress; not used in benchmarks | [README](src/main/resources/setupD/README.md) |
| [`prod.min`](src/main/resources/prod.min/README.md) | Production query version 1: the plain out-of-the-box set (`setupA.fix`) changed only as far as the JSON (`VARIANT`) type requires | [README](src/main/resources/prod.min/README.md) |
| [`prod.idx`](src/main/resources/prod.idx/README.md) | Production query version 2: `prod.min` with `has` rewritten to `SEARCH` so the queries use the index; no other tuning. **min vs idx**: `prod.min` runs the plain queries on the indexed table, `prod.idx` runs the index-using rewrite; the better of the two is the indexed out-of-the-box result | [README](src/main/resources/prod.idx/README.md) |

## Schema and ingest files

`src/main/resources` holds the table definitions and loads as **pairs**: `schema_NN.sql`  
creates a database and its `public.logs_c` table, `ingest_NN.sql` loads the data into it.  
`bootstrap.sql` is the entry point: it stages the raw 1 TB CSV.gz files from the external  
S3 stage into `RAW_STAGE/1TB/`. `ingest_01.sql` is the base load (`COPY INTO` from that  
stage, in file order) into the vanilla table of `schema_01.sql`. `ingest_02.sql`–  
`ingest_12.sql` fill the other tables with `INSERT INTO ... FROM simple_schema.public.logs_c ORDER BY timestamp` (an idealized time-ordered feed from the base table); `ingest_22.sql`  
and `ingest_23.sql` load directly from the stage like `ingest_01.sql`. The clone schemas  
(13–21, 24, 25) are zero-copy clones and need no ingest file.

| Schema | Database name | `Properties` | Clustering | Search optimization | Loaded / cloned from |
| --- | --- | --- | --- | --- | --- |
| `schema_01` | `simple_schema` | VARCHAR | none (vanilla) | no | `ingest_01`: `COPY` from the staged raw files (`RAW_STAGE/1TB/`) |
| `schema_02` | `simple_schema_ordered` | VARCHAR | none | no | `ingest_02`: from the base table `simple_schema` (01), `ORDER BY timestamp` |
| `schema_03` | `..._cluster_time` | VARCHAR | day | no | `ingest_03`: from base table (01), time-ordered |
| `schema_04` | `..._cluster_time_level` | VARCHAR | day, level | no | `ingest_04`: from base table (01), time-ordered |
| `schema_05` | `..._cluster_time_level_source` | VARCHAR | day, level, source | no | `ingest_05`: from base table (01), time-ordered |
| `schema_06` | `..._cluster_day_level_hour_source` | VARCHAR | day, level, hour, source | no | `ingest_06`: from base table (01), time-ordered |
| `schema_07` | `..._cluster_day_source_hour_level` | VARCHAR | day, source, hour, level | no | `ingest_07`: from base table (01), time-ordered |
| `schema_08` | `..._cluster_day_level_source_hour` | VARCHAR | day, level, source, hour | no | `ingest_08`: from base table (01), time-ordered |
| `schema_09` | `..._cluster_hour_level_source` | VARCHAR | hour, level, source | no | no ingest file; intended from base table (01) |
| `schema_10` | `variant_..._day_level_source_hour` | VARIANT (durations stay text) | day, level, source, hour | no | `ingest_10`: from base table (01), `TRY_PARSE_JSON(properties)`, time-ordered |
| `schema_11` | `variant_schema_time_opt_...` | VARIANT, durations converted to INT µs | day, level, source, hour | no | `ingest_11`: from base table (01), duration conversion in the `SELECT`, time-ordered |
| `schema_12` | `..._retry` | VARIANT, INT µs | day, level, source, hour | no | `ingest_12`: copy of schema_11's table, time-ordered |
| `schema_13` | `..._clone` | VARCHAR | shared with 08 | no | zero-copy clone of schema_08's table |
| `schema_14` | `..._clone_sos` | VARCHAR | shared with 08 | `EQUALITY(ClientRequestId)` + `FULL_TEXT` on 7 text columns | zero-copy clone of schema_08's table |
| `schema_15`/`16` | `variant ..._clone` / `_sos` | VARIANT | shared with 10 | 16: as 14 | zero-copy clones of schema_10's table |
| `schema_17`/`18` | `variant time-opt ..._clone` / `_sos` | VARIANT, INT µs | shared with 12 | 18: as 14 | zero-copy clones of schema_12's table |
| `schema_19`/`20` | `simple_schema_clone` / `_sos` | VARCHAR | none | 20: `FULL_TEXT` on 7 text columns | zero-copy clones of schema_01's table |
| `schema_21` | `simple_schema_clone_sos_source` | VARCHAR | none | as 20 + `EQUALITY(Source)` | zero-copy clone of schema_01's table |
| `schema_22` | `simple_schema_cluster_day` | VARCHAR | day | no | `ingest_22`: `COPY` from the staged raw files |
| `schema_23` | `production_variant` | VARIANT (parsed at load) | none | no | `ingest_23`: `COPY` from the staged raw files, `PARSE_JSON` in the `COPY` |
| `schema_24` | `production_variant_full_text` | VARIANT | none | `FULL_TEXT` on 7 text columns | zero-copy clone of schema_23's table |
| `schema_25` | `production_variant_dataidx` | VARIANT | none | `EQUALITY(Source, ClientRequestId)` + `FULL_TEXT(Message, Properties)` | zero-copy clone of schema_23's table |

## Configuration parameters

Connection parameters:

| Parameter | Description |
| --- | --- |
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

Every benchmark query is tagged via `alter session set query_tag = '<queryid>---<threadcount> threads'`, so that the metrics can be attributed to exactly  
one query id and thread count; the setup statements (`USE_CACHED_RESULT`, query tag)  
stay untagged.

In `cleanup()`, each client unsets the query tag and closes its statements and  
connection. When the last client thread finishes, the client collects the server-side  
metrics once:

1.  It waits 15 s for the statistics to appear, then polls  
    `table(information_schema.query_history())` up to 10 times with increasing backoff  
    (20 s x attempt), until it has as many rows as queries were executed.
2.  The metrics query selects `query_tag`, `query_text`, `execution_status`,  
    `total_elapsed_time` and `start_time` (as epoch milliseconds) for rows with the  
    session query tag, `execution_status = 'SUCCESS'`, `query_type not like 'ALTER_SESSION'`, `query_text not like '%ycsb-metrics%'` (this keeps the metrics  
    query itself out of the result; the attempt number in its marker comment makes each  
    retry a distinct query text, so the result cache cannot serve a stale result), and  
    `start_time` not earlier than the client start, ordered by `start_time`.
3.  Each row is printed to stderr as a `metric:` line, followed by the header  
    `query, start_time, duration_ms` and one  
    `ServerSide-<query>-<n>clients,<start_ms>,<total_elapsed_time>` line per execution,  
    where `<query>` and `<n>` are parsed back out of the query tag. If fewer rows than  
    executed queries are found, a warning with the expected and actual counts is printed.