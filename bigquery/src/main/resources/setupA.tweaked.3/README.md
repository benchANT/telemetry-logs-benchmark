# setupA.tweaked.3

Only Q15, to measure what the average as sum / count (change (d) of `setupA.tweak.2`) does to the latency of the original Q15, against `setupA.search.N/query15` in the same run.

`query15` is byte-identical to `setupA.tweaked/query15`: `setupA.search.N/query15` with `safe_divide(sum(CpuTimeUs), count(CpuTimeUs)) / 1000000` instead of `avg(CpuTimeUs) / 1000000`, and a comment why (reproducible results; semantics in `setupA.tweak.2`, (d)). The other query files are absent; the client skips missing query files.
