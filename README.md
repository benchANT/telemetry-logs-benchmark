<!--
Copyright (c) 2012 - 2020 YCSB contributors.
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

Telemetry Logs Benchmark
====================================

A benchmark for analytical queries on large telemetry log data sets, based on the
[Microsoft Telemetry Logs Benchmark](https://github.com/microsoft/TelemetryLogsGeneratorAndBenchmark).
It runs a fixed set of 19 analytical queries over the log data set and measures the
server-side execution time of each query, so that log-data systems can be compared on
the same workload under the same rules.

This repository is derived from the
[Yahoo! Cloud Serving Benchmark (YCSB)](https://github.com/brianfrankcooper/YCSB).

How it works
------------

The benchmark workload (`site.ycsb.workloads.AnalyticsQueryWorkload` in the core
module) executes one analytical query at a time. The queries are plain resource files
`query01`–`query19` inside a query-set directory on the classpath; a run selects the
query set with the `analytics.searchprefix` property and the query with
`analytics.queryid`. Each run executes the selected query `operationcount` times in a
row (typically 20), one thread at a time, against the database named by `table`, and
the client records the server-side execution time of every execution. The latency of a
query is the mean of its last 10 executions (the first 10 are warm-up); a full benchmark
run executes all 19 queries in order Q01–Q19, and the overall score is the sum of the
19 per-query latencies.

Database bindings
-----------------

Each binding is a module of its own; its README describes the build, the configuration
parameters, the query sets and the schema and load files of its tables:

* [BigQuery](bigquery/README.md)
* [ClickHouse](clickhouse/README.md)
* [Edelbyte](edelbyte/README.md) (query set, schema and load files; the binding itself is not yet available)
* [Snowflake](snowflake/README.md)

Results
-------

`results/clickhouse/` holds the run files of our
[ClickHouse tuning article](https://benchant.com/blog/clickhouse-telemetry-benchmark), one
folder per pass: `<cluster shape>/<batch>/<query set>-<database>/query<N>/0_run.txt`. Each
`0_run.txt` is the output of one run of a query, with the server-side execution time of
each execution (`ServerSide-…` lines). Credentials and host names are redacted.

`results/bigquery/` holds the run files of our BigQuery tuning article in the same layout, with the
compute setting in place of the cluster shape (`1TB_50-slots-compute`, `1TB_50-slots-compute_BI-50`). Project,
account and path names are redacted.

`results/snowflake/` holds the run files of our
[Snowflake tuning article](https://benchant.com/blog/snowflake-telemetry-benchmark) in the same
layout, with the warehouse in place of the cluster shape (`1TB-S_Gen1`: Gen1 Small, `1TB-XS_Gen2`:
Gen2 X-Small). User, account and host names and tokens are redacted.

`results/edelbyte/` holds the Edelbyte run files of our
[comparison article](https://benchant.com/blog/edelbyte-new-on-the-market) and its
[technical companion](https://benchant.com/blog/edelbyte-snowflake-bigquery-clickhouse-technical-companion)
in the same layout, with the cluster size in place of the cluster shape (`1TB_12cores-300GB`:
12 cores, 300 GB of hot cache). Host names, service accounts and paths are redacted.

License
-------

Apache License, Version 2.0 — see [LICENSE](LICENSE) and [NOTICE.txt](NOTICE.txt).
