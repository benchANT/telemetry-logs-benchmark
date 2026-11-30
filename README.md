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
[Yahoo! Cloud Servicing Benchmark (YCSB)](https://github.com/brianfrankcooper/YCSB).

License
-------

Apache License, Version 2.0 — see [LICENSE](LICENSE) and [NOTICE.txt](NOTICE.txt).
