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

# Google BigQuery binding

Database binding for [Google BigQuery](https://cloud.google.com/bigquery), using the
`com.google.cloud:google-cloud-bigquery` client library. Authentication is by service
account key file.

## Build

From the repository root, build all modules with `mvn package`, or only this binding
with its dependencies:

```
mvn -pl com.benchant.telemetry-benchmark:bigquery-binding -am package -DskipTests
```

The module produces `bigquery/target/bigquery-binding-<version>.jar`. The query sets
and the schema/ingest files under `src/main/resources` are packaged into the jar.

## Query sets

All query sets live under `src/main/resources/<set>/` as `query01`-`query19` plus a
`README.md` with the full change log. Overview:

| Query set | Origin and what changed | Details |
|---|---|---|
| [`setup.Github`](src/main/resources/setup.Github/) | Upstream origin: GigaOm's BigQuery files as published in Microsoft's repository; unmodified reference, not runnable on the benchmark tables — do not modify | — |
| [`setup0`](src/main/resources/setup0/README.md) | GigaOm's queries (from `setup.Github`) adapted to the benchmark tables; reference baseline for reproducing GigaOm's setup | [README](src/main/resources/setup0/README.md) |
| [`setupA`](src/main/resources/setupA/README.md) | Base port: `setup0` corrected query by query to return what the ADX queries of the original benchmark return | [README](src/main/resources/setupA/README.md) |
| `setupA.search` | `setupA` with every KQL `has` filter as BigQuery `SEARCH` instead of the word-boundary regex | [README](src/main/resources/setupA.search/README.md) |
| `setupA.search.2`–`.5`, `.N` | Q04 variants (one `SEARCH` over 7 columns; `SEARCH` on indexed columns + regex on the rest; probes on single columns) and best-per-query selection | [`.2`](src/main/resources/setupA.search.2/README.md), [`.3`](src/main/resources/setupA.search.3/README.md), [`.4`](src/main/resources/setupA.search.4/README.md), [`.5`](src/main/resources/setupA.search.5/README.md), [`.N`](src/main/resources/setupA.search.N/README.md) |
| `setupA.tweak`, `setupA.tweak.2` | `.search.N` + SQL-level rewrites keeping semantics (all candidate rewrites, including those without effect) | [`.tweak`](src/main/resources/setupA.tweak/README.md), [`.tweak.2`](src/main/resources/setupA.tweak.2/README.md) |
| `setupA.tweaked` (+ `.2`, `.3`, `.2.nosearch`) | Final set of the query rewrites: fastest measured version per query; `.2` adds the general duration parser, `.3` is Q15 only, `.2.nosearch` drops `SEARCH` (for BI Engine) | [`.tweaked`](src/main/resources/setupA.tweaked/README.md), [`.2`](src/main/resources/setupA.tweaked.2/README.md), [`.3`](src/main/resources/setupA.tweaked.3/README.md), [`.2.nosearch`](src/main/resources/setupA.tweaked.2.nosearch/README.md) |
| [`setupB`](src/main/resources/setupB/README.md) | `setupA.tweaked` for `Properties` as `JSON` instead of `STRING` | [README](src/main/resources/setupB/README.md) |
| [`setupC`](src/main/resources/setupC/README.md) | `setupB` with durations inside `Properties` stored as integer microseconds | [README](src/main/resources/setupC/README.md) |
| [`prod.min`](src/main/resources/prod.min/README.md) | The plain set (`setupA`) changed only as far as the `JSON` type requires | [README](src/main/resources/prod.min/README.md) |
| [`prod.idx`](src/main/resources/prod.idx/README.md) | `prod.min` with the five term searches rewritten to `SEARCH` so that they can use the search index; no other tuning | [README](src/main/resources/prod.idx/README.md) |

## Schema and ingest files

`src/main/resources` holds table definitions and loads as **pairs**: `schema_NN.sql`
creates a dataset (schema) and its `logs` table, `ingest_NN.sql` loads the data into it
(from Cloud Storage, or by `INSERT ... SELECT` from another table). All tables are
partitioned by `TIMESTAMP_TRUNC(Timestamp, DAY)` unless noted. Compact overview:

| Schema | Dataset / table | `Properties` | Clustering | Search index | Loaded by |
|---|---|---|---|---|---|
| `schema_00` | `basic.logs` | STRING | none | no | `ingest_00`: load from Cloud Storage |
| `schema_01` | `basic_insert_by_time.logs` | STRING | none | no | `ingest_01`: `INSERT ... SELECT` from `basic.logs`, rows in time order |
| `schema_02` | `basic_partition_hour.logs` | STRING | none, hour partitions | no | `ingest_02`: from storage |
| `schema_03` | `cluster_level_source.logs` | STRING | Level, Source | no | `ingest_03`: from storage |
| `schema_04` | `cluster_source_level.logs` | STRING | Source, Level | no | `ingest_04`: from storage |
| `schema_05` | `cluster_level_source_timestamp.logs` | STRING | Level, Source, Timestamp | no | `ingest_05`: from storage |
| `schema_06` | `cluster_level_timestamp_source.logs` | STRING | Level, Timestamp, Source | no | `ingest_06`: from storage |
| `schema_07` | `cluster_timestamp_level_source.logs` | STRING | Timestamp, Level, Source | no | `ingest_07`: from storage |
| `schema_08` | `cluster_level_source_partition_hour.logs` | STRING | Level, Source, hour partitions | no | `ingest_08`: from storage |
| `schema_09` | `cluster_level_source_timestamp_partition_hour.logs` | STRING | Level, Source, Timestamp, hour partitions | no | `ingest_09`: from storage |
| `schema_10` | `cluster_level_source_timestamp_idx_message_clientrequestid.logs` | STRING | Level, Source, Timestamp | `Message`, `ClientRequestId` | `ingest_10`: from storage |
| `schema_11` | `..._idx_clientrequestid_noop.logs` | STRING | Level, Source, Timestamp | `ClientRequestId` with `NO_OP_ANALYZER` | `ingest_11`: from storage |
| `schema_12` | `..._idx_clientrequestid_noop` (Component added) | STRING | Level, Source, Component, Timestamp | `ClientRequestId` NO_OP | `ingest_12`: from storage |
| `schema_15` | `..._idx_clientrequestid_noop_json.logs` | JSON | Level, Source, Timestamp | as 11 | `ingest_15`: `INSERT ... SELECT` from the table of `schema_11`, converts `Properties` to JSON |
| `schema_16` | `..._json_intdur.logs` | JSON, durations as INT µs | Level, Source, Timestamp | as 11 | `ingest_16`: `INSERT ... SELECT` from the table of `schema_15` with duration conversion |
| `schema_17` | `production_json_idx.logs` | JSON | none, day partitions | `logs_idx_all` (all text columns) | `ingest_17`: from storage |
| `schema_18` | `production_json_dataidx.logs` | JSON | none, day partitions | `logs_idx_data` (chosen by the data: `Source`, `Level`, `ClientRequestId`, `Message`, `Properties`) | `ingest_18`: from storage |
| `schema_19` | `production_json_dataidx_hour.logs` | JSON | none, hour partitions | as 18 | `ingest_19`: from storage |
| `schema_20` | `production_json_hour.logs` | JSON | none, hour partitions | no | clone of the table of `schema_19` (no ingest file) |
| `schema_21` | `production_json_idx_hour.logs` | JSON | none, hour partitions | `logs_idx_all` | `ingest_21`: clone of the table of `schema_20` |

## Configuration parameters

| Parameter | Description |
|---|---|
| `bigquery.projectid` | GCP project id (required) |
| `bigquery.authfile` | Path to the service-account key JSON file (required) |
| `bigquery.location` | Location/region, e.g. `europe-west4` (required for the reservation check and metrics) |
| `bigquery.database` | Dataset to query (required) |
| `bigquery.usecache` | `true` to allow BigQuery's query cache; default `false` sets `useQueryCache=false` on the metrics query and disables the cache per job |
| `bigquery.jobcreationmode` | `required` (default) or `optional` — whether every query must run as a job |
| `bigquery.reservation` | Reservation name all jobs of the run must use; empty (default) = on-demand. Checked once at start with a labeled `SELECT 1` job; the run aborts if the job did not use the expected reservation |

Benchmark parameters (see the top-level README): `table`, `analytics.queryid`,
`analytics.searchprefix`, plus the usual `operationcount`, `threads`, `measurementtype`,
`printqueryresults`, `debug`.

## Running

```
bin/ycsb.sh run bigquery \
  -threads 1 \
  -p operationcount=20 \
  -p workload=site.ycsb.workloads.AnalyticsQueryWorkload \
  -p analytics.queryid=1 \
  -p analytics.searchprefix=<query set directory> \
  -p bigquery.projectid=<project> \
  -p bigquery.authfile=<path-to-key.json> \
  -p bigquery.location=<location> \
  -p bigquery.database=<dataset> \
  -p bigquery.usecache=false \
  -p measurementtype=raw \
  -p printqueryresults=true
```

## Concurrency

The client is safe for concurrent execution under the benchmark's one-DB-instance-per-
client-thread model. The shared `BigQuery` service object is thread-safe; it is created
once by the first thread inside `synchronized (BigQueryClient.class)`. The shared
mutable state — `activeThreads`, `globalQueryCount`, `initTimestamp`, `initFailure` — is
only touched inside that same monitor; `initFailure` makes all later threads fail fast
instead of using a half-initialized client. Per-thread state (query counter, label map)
is instance state.

## Server-side metrics and cleanup

Each query job is labeled (`query` = `<queryid>---<threadcount>threads`, `thread`,
`run` = the client's init timestamp). In `cleanup()`, when the last thread finishes, the
client collects server-side metrics: after a 15 s wait it polls
`` `region-<location>`.INFORMATION_SCHEMA.JOBS `` (up to 10 times, 20 s x attempt
backoff) for jobs carrying the run label, reading job id, query label, state, error,
creation/start/end times, cache hit, slot ms, bytes processed/billed, reservation, edition,
optimization details, search-index usage, and BI Engine statistics. The metrics query
itself runs with `useQueryCache=false` and no labels, so it is not counted. Jobs that are
not `DONE` or have an error are excluded from the output; each remaining job is printed as
a `metric:` line plus one `ServerSide-<query>-<n>clients,<creation_ms>,<duration_ms>`
line (duration = `end_time - creation_time`, the full wall-clock time including PENDING).
A reservation check (`checkReservation`) verifies that every job used the expected
reservation (or on-demand). At start, `checkReservationAtStart()` runs a labeled `SELECT 1`
and retries the `INFORMATION_SCHEMA.JOBS` lookup until the check job appears, aborting
the run if the reservation does not match.
