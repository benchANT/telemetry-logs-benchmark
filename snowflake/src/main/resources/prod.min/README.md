# prod.min

Production evaluation (`EVALUATION_METHODOLOGY.md`, Section 10), query version 1: "the plain out-of-the-box query set, changed only as far as the JSON type requires". The plain out-of-the-box query set is `../setupA.fix`. Created on 2026-11-14 as a copy of `../setupA.fix/query01` to `query19` (user: two query sets named as for ClickHouse and BigQuery, `prod.min` and `prod.idx`). Each change was shown to the user and made after the user's go.

Two kinds of changes:

- **For the `VARIANT` column** (what Section 10 asks for), taken from `../setupB.fix`: no `PARSE_JSON` at query time, and `Properties::string` where a regex needs text. The trailing comma in `setupB.fix`'s Q13 was removed.
- **The two semantic corrections of `../setupA.fix.2`** (user's request): the general duration parser (Q13, Q14, Q15) and the anchoring of KQL `parse` (Q07, Q17, Q18). This goes beyond "changed only as far as the JSON type requires"; it is a recorded deviation. On the calibration table, `setupA.fix.2` returned the same rows as `setupA.fix`.

**Not based on** `../setupB.search` or `../setupB.tweaked`: they derive from the tuned `.tweaked` sets, and version 1 must not contain tuning.

## Tables

All three tables hold the same rows, loaded once into `production_variant` from the stage in file order on the Gen2 X-Small warehouse (2026-11-13, 17:57-18:58 CET). Properties of the load:
- `Properties` is `VARIANT`, filled with `PARSE_JSON($8)` in the `COPY`;
- the durations stay text inside it;
- an empty value is SQL NULL;
- no clustering key; 5,305 micro-partitions.

The two indexed tables are zero-copy clones of it.

| Configuration | Database (scripts) | Index (search optimization) |
|---|---|---|
| no index | `production_variant` (`schema_23.sql`, `ingest_23.sql`) | none |
| A | `production_variant_full_text` (`schema_24.sql`) | `FULL_TEXT(Source, Node, Level, Component, ClientRequestId, Message, Properties)`, `DEFAULT_ANALYZER` |
| C (data-based; the reported configuration) | `production_variant_dataidx` (`schema_25.sql`) | `EQUALITY(Source, ClientRequestId)`, `FULL_TEXT(Message, Properties)`, `DEFAULT_ANALYZER` |

Decisions, data facts, build costs and sizes: `snowflake/LABOUR_REPORT.md`, sections from "2026-11-13: Production: `Properties` as JSON" to "2026-11-16: Production: search index on `production_variant_dataidx` (configuration C)".

## Changes against `setupA.fix` (7 queries)

| Query | `setupA.fix` | `prod.min` |
|---|---|---|
| Q04 | `regexp_like(Properties, '.*\bInternal\b.*', 'is')` | `regexp_like(Properties::string, '.*\bInternal\b.*', 'is')` |
| Q07 | `regexp_substr(Message, 'Exception=([^;]*);', 1, 1, 'e', 1)` | `regexp_substr(Message, '^Exception=([^;]*);', 1, 1, 'e', 1)` |
| Q13 | `PARSE_JSON(Properties) as JProperties`; `regexp_like(Properties, '.*\bparquet\b.*', 'is')`; `duration` with the `[1.]hh:mm:ss[.f]` parser (3×) | `Properties as JProperties`; `regexp_like(Properties::string, '.*\bparquet\b.*', 'is')`; `JProperties:duration::string` with the general parser (3×) |
| Q14 | `PARSE_JSON(Properties) as JProperties`; `downloadDuration` with the `[1.]hh:mm:ss[.f]` parser | `Properties as JProperties`; `JProperties:downloadDuration::string` with the general parser |
| Q15 | `PARSE_JSON(Properties) as JProperties`; `cpuTime` with the `[1.]hh:mm:ss[.f]` parser (2×) | `Properties as JProperties`; `JProperties:cpuTime::string` with the general parser (2×) |
| Q17 | `PARSE_JSON(Properties) as Properties`; `regexp_substr(Message, '\$\$IngestionCommand table=([^ ]*) ', ...)` | `Properties`; `regexp_substr(Message, '^\$\$IngestionCommand table=([^ ]*) ', ...)` |
| Q18 | as Q17 | as Q17 |

- Regex patterns are shown as the regex itself; in the SQL files, backslashes are doubled inside the string literals.
- The general parser and its probe on literals: `../setupA.fix.2/README.md`, "The general duration parser".
- The other 12 queries are byte-identical to `setupA.fix` (`diff`, 2026-11-16). The files have CR LF line ends, as `setupA.fix`.

## Semantics

Same as `setupA.fix` (`../setupA.fix/README.md`, including its known deviations from ADX) with the corrections of `setupA.fix.2`, and these differences:

- **Field reads (Q13-Q15, Q17, Q18).** `JProperties:x` reads the field from the stored `VARIANT`, without parsing at query time. The stored values equal those of `TRY_PARSE_JSON` on the text table (load checks 2a-2c: the same counts of objects, arrays and NULLs, the same eight keys with one type each; `snowflake/LABOUR_REPORT.md`, section "2026-11-13: Production: load of `production_variant`").
- **Durations (Q13-Q15)** are text inside the `VARIANT`. `::string` gives that text, and the general parser reads it as in `setupA.fix.2`: any number of days, the fraction truncated to microseconds, NULL for anything else.
- **Term searches over `Properties` (Q04, Q13)** run on `Properties::string`, the JSON text of the stored value, not the text in the files.
  - The text form of an array has double quotes instead of the files' single quotes.
  - Key order and spacing of the objects weren't checked.
  - Neither moves the word boundaries of a whole-word search for `Internal` or `parquet`.
- **Empty `Properties`** are SQL NULL, as in the text tables of the calibration (the reference prints `Properties=null`). `regexp_like` on NULL is NULL, which acts as false in a `where` clause, as before.
- **Q04's output:** `select *` returns `Properties` as `VARIANT`. In all 24 result rows it is NULL, in the reference too, so the different print form of `VARIANT` values isn't exercised by this result.

## Indexes

`prod.min` isn't written for the indexes, but some of its filters can use them:

- **`=` and `IN` on `Source`** (Q06, Q10, Q13, Q15, Q17-Q19) **and on `ClientRequestId`** (Q05):
  - In C, `EQUALITY(Source, ClientRequestId)` serves them, the documented case.
  - In A, `FULL_TEXT` served them too, which the documentation doesn't describe ("only `SEARCH` and `SEARCH_IP`"). Measured: Q05 read 16, Q06 299, Q10 287 of 5,305 micro-partitions (batch 1, statement 6).
  - In C, `EQUALITY(Source)` reads exactly the same micro-partitions as A's `FULL_TEXT` (batch 2).
  - In A, Q05 took about 470 ms, against about 150 ms in C, with the same 16 micro-partitions:
    - most of the difference is compilation (290 against 73 ms in the calibration's equivalent), presumably the lookup of the GUID's five tokens;
    - A also read more bytes within the 16 micro-partitions (85-127 against 18-19 MB).
- **The regexes on `Message` and `Properties`** can't use `FULL_TEXT`, which serves only `SEARCH`.
- **`Level`, `Component`, `Node in (select ...)`:** no index in C. In A, the `FULL_TEXT` on `Level` and `Component` didn't prune.
- **Time windows:** pruned by the min/max metadata of the micro-partitions in all three tables, because the load kept the hour order (`snowflake/LABOUR_REPORT.md`, section "2026-11-16: Production: an ordering key to match the day partitions ...").

## Result checks

Every execution of every query returned the same rows as the first execution of `setupA.fix` in the reference batch `results/snowflake/1TB_4cores-16GB-3replicas-calibration-S_Gen1/2026-10-23_12-52-40`. Rows were compared whitespace-normalized and order-insensitively, Q10 above its tie. This holds for:
- the test run `results/snowflake/1TB-XS_Gen2-production-test/2026-11-14_22-30-57` (one execution per query, on A);
- batches 1-3 below (20 executions per query).

## Benchmark results

`GEN2_XSMALL` (Gen2 X-Small), Enterprise Edition, server version 10.41.101, label `1TB-XS_Gen2-production`. Sum over the 19 queries of the mean of executions 11-20:

| Table | Batch (`results/snowflake/1TB-XS_Gen2-production/`) | Total (ms) |
|---|---|---:|
| C, `production_variant_dataidx` | `2026-11-16_07-54-39` (batch 2) | 80,598.9 |
| A, `production_variant_full_text` | `2026-11-14_23-12-37` (batch 1) | 80,935.9 |
| A, `production_variant_full_text` | `2026-11-16_07-54-39` (batch 2) | 82,855.6 |
| no index, `production_variant` | `2026-11-16_10-18-24` (batch 3) | 122,877.8 |

- **The faster query version is `prod.idx`** (`../prod.idx/README.md`). `prod.min` is reported next to it as Section 10 asks.
- **For comparison, the plain out-of-the-box setup:** `setupA.fix` on `simple_schema` took 159,949.7 ms (`results/snowflake/1TB-XS_Gen2/2026-11-09_21-16-40`).
  - That table was loaded from the same files on the Gen1 Small warehouse, which gave it another micro-partition layout.
  - Without an index, the source queries run about twice as fast on `production_variant` (section "batch 3" of the lab report). So the comparison of the index and the query set with the plain setup belongs on the same table: C against no index, -34.4%.
- Per query: `snowflake/LABOUR_REPORT.md`, sections "batch 1", "batch 2" and "batch 3".
