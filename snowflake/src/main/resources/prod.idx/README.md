# prod.idx

Production evaluation (`EVALUATION_METHODOLOGY.md`, Section 10), query version 2: "a version rewritten so that the queries can use the index (for example a term-search function instead of a regular expression), without any other tuning". Created on 2026-11-14 as a copy of `../prod.min/query01` to `query19` (user: two query sets named as for ClickHouse and BigQuery). The five KQL `has` filters become `SEARCH` calls with the default analyzer, the analyzer of the `FULL_TEXT` access paths (`DEFAULT_ANALYZER`). Each change was shown to the user and made after the user's go.

**Origin.**
- The `SEARCH` forms are those of the calibration's `.search` sets (2026-10-24). Q04 is byte-identical to `../setupB.search/query04`.
- The `.search` sets are built on the tuned `.tweaked` sets, so `prod.idx` takes only these five lines from them. Everything else stays as in `prod.min`. For example, Q01 keeps the `Collate(Level, '')` of `setupA.fix`, which `.tweaked` had dropped.

`prod.idx` runs on the same three tables as `prod.min` (`../prod.min/README.md`, "Tables"): `production_variant` (no index), `production_variant_full_text` (configuration A) and `production_variant_dataidx` (configuration C, the reported configuration).

## Changes against `prod.min` (5 queries)

| Query | `prod.min` | `prod.idx` |
|---|---|---|
| Q01 | `regexp_like(Message, '.*\benabled\b.*', 'is')` | `search(Message, 'enabled')` |
| Q02 | `regexp_like(Message, '.*\bSafeArrayRankMismatch\b.*', 'is')` | `search(Message, 'safeArrayRankMismatch')` |
| Q04 | seven `regexp_like(<col>, '.*\bInternal\b.*', 'is')` joined with `or`, the one on `Properties` over `Properties::string` | `search((Source, Node, Level, Component, ClientRequestId, Message, Properties), 'Internal')` |
| Q10 | `regexp_like(Message, '.*\bDownloaded\b.*', 'is')` | `search(Message, 'downloaded')` |
| Q13 | `regexp_like(Properties::string, '.*\bparquet\b.*', 'is')` | `search(Properties, 'parquet')` |

- Regex patterns are shown as the regex itself; in the SQL files, backslashes are doubled.
- The other 14 queries are byte-identical to `prod.min` (`diff`, 2026-11-16), and so are the other lines of the five. The files have CR LF line ends.

## Which filters can use an index

According to [SEARCH](https://docs.snowflake.com/en/sql-reference/functions/search) and [search optimization for text queries](https://docs.snowflake.com/en/user-guide/search-optimization/text-queries):
- a `FULL_TEXT` access path serves `SEARCH` only if its analyzer is the one of the call;
- and only if it covers every column the call searches.

| Filter | Queries | A (`FULL_TEXT` on all seven text columns) | C (`EQUALITY(Source, ClientRequestId)`, `FULL_TEXT(Message, Properties)`) |
|---|---|---|---|
| `SEARCH` on `Message` | Q01, Q02, Q10 | covered | covered |
| `SEARCH` on `Properties` | Q13 | covered | covered |
| `SEARCH` over all seven columns | Q04 | covered | not covered |
| `=`, `IN` on `Source`, `ClientRequestId` | Q05, Q06, Q10, Q13, Q15, Q17-Q19 | as in `prod.min` (`FULL_TEXT`; not documented) | as in `prod.min` (`EQUALITY`) |

**Observed on A** (batch 1: `QUERY_INSIGHTS`, micro-partitions per query, operator statistics; `snowflake/LABOUR_REPORT.md`, section "batch 1"):
- **Q02:** the only query in which `SEARCH` prunes: 2,984 instead of 5,305 micro-partitions (-44%).
- **Q10 and Q13:** read the same micro-partitions as in `prod.min`. Their terms occur in every micro-partition (`downloaded` is a word of a template in 13.7% of the rows, `parquet` one of four formats), so only the `Source` filter prunes.
- **Q01 and Q04:** don't use search optimization at all; Q04's plan is a plain `TableScan` of the hour. For Q01, the term `enabled` is in 27.5% of the rows. Q04's term is rare (24 rows in the hour); why the optimizer skipped the access path isn't documented.
- **On C** (batch 2): the same micro-partitions as on A in every query; Q02 2,984. Search optimization was used by the same 17 queries (`snowflake/LABOUR_REPORT.md`, section "batch 3", results of statements 3-6).

## Semantics

Same as `prod.min` (`../prod.min/README.md`), with this difference: **KQL `has` is expressed with `SEARCH`** instead of a word-boundary regex.

- **How `SEARCH` matches.** With the default analyzer, `SEARCH` splits the text at whitespace and at ``[ ] ; < > ( ) { } | ! , ' " * & ? + / : = @ . - $ % \ _``, and matches case-insensitively.
  - It agrees with KQL `has` (term = maximal alphanumeric run), except where a term touches a non-alphanumeric character that isn't a delimiter (`#`, `^`, `~`, the backtick, non-ASCII punctuation).
  - Unlike the `\b` regex, it also splits at `_`.
- **Data check** (2026-10-24; `snowflake/LABOUR_REPORT.md`, "Appendix: data check for `.search`"). In each query's scope, `SEARCH` and an exact emulation of KQL `has` select the same rows:
  - for all five queries on the text table;
  - for Q04 and Q13 also on a `VARIANT` table.
- **`SEARCH` on `VARIANT`** (Q04, Q13): "VARIANT, ARRAY, and OBJECT data is converted to text for searching" ([SEARCH](https://docs.snowflake.com/en/sql-reference/functions/search)). Whether object keys are searched as well isn't documented; neither `Internal` nor `parquet` is a key.
- **Several columns** (Q04): `SEARCH` returns TRUE as soon as one column contains the term. It returns NULL when none does and at least one column is NULL, which acts as false in a `where` clause; that is the same result as the seven `regexp_like` joined with `or`.

## Result checks

Every execution of every query returned the same rows as the first execution of `setupA.fix` in the reference batch `results/snowflake/1TB_4cores-16GB-3replicas-calibration-S_Gen1/2026-10-23_12-52-40`. Rows were compared whitespace-normalized and order-insensitively, Q10 above its tie. This holds for:
- the test run `results/snowflake/1TB-XS_Gen2-production-test/2026-11-14_22-30-57` (one execution per query, on A);
- batches 1-4 below (20 executions per query).

## Benchmark results

`GEN2_XSMALL` (Gen2 X-Small), Enterprise Edition, server version 10.41.101, label `1TB-XS_Gen2-production`. Sum over the 19 queries of the mean of executions 11-20:

| Table | Batch (`results/snowflake/1TB-XS_Gen2-production/`) | Total (ms) |
|---|---|---:|
| **C, `production_variant_dataidx`** | `2026-11-16_07-54-39` (batch 2) | **57,077.5** |
| C, `production_variant_dataidx` | `2026-11-16_13-18-31` (batch 4) | 57,674.8 |
| A, `production_variant_full_text` | `2026-11-14_23-12-37` (batch 1) | 57,456.0 |
| A, `production_variant_full_text` | `2026-11-16_07-54-39` (batch 2) | 57,781.8 |
| no index, `production_variant` | `2026-11-16_10-18-24` (batch 3) | 118,488.4 |

**`prod.idx` on C is the indexed out-of-the-box result for Snowflake: 57,077.5 ms** (best of two batches; batch 4: +1.0%).
- 29.2% below `prod.min` on the same table;
- 51.8% below `prod.idx` on the same table without an index;
- 83.5 USD per 1,000 passes (Enterprise Edition, 1.35 credits per hour, 3.90 USD per credit, pro-rated).
- One-time costs of C's index: build 0.692 credits (billed, 2.70 USD) and 0.19 GB of storage.
- A first start of batch 4 (`2026-11-16_12-52-01`) used the unindexed table by mistake, was stopped, and isn't evaluated.

**Comparison with the plain setup:**
- The plain out-of-the-box setup (`setupA.fix` on `simple_schema`) took 159,949.7 ms (`results/snowflake/1TB-XS_Gen2/2026-11-09_21-16-40`).
- That table has a different micro-partition layout (loaded on the Gen1 Small warehouse). The fair comparison of index and query version is therefore on the same table: see above.
- Without an index, `SEARCH` saves 3.6% against the regexes; with the index, Q02 gains a further 44% through pruning.

Per query: `snowflake/LABOUR_REPORT.md`, sections "batch 1", "batch 2" and "batch 3".
