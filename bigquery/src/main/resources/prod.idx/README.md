# prod.idx

`prod.min` rewritten so that the queries can use a search index, for example a term-search function instead of a regular expression, without any other tuning. Five term searches are rewritten.

Meant for the tables of `prod.min` that have a search index: `production_json_idx` (`schema_17.sql`) and `production_json_idx_hour` (`schema_21.sql`) with the index `logs_idx_all` on `ALL COLUMNS` (the six `STRING` columns and the string values in `Properties`), and `production_json_dataidx` (`schema_18.sql`) and `production_json_dataidx_hour` (`schema_19.sql`) with the index `logs_idx_data` on `Source`, `Level`, `ClientRequestId`, `Message` and `Properties`. All indexes use `LOG_ANALYZER` and `default_index_column_granularity = 'COLUMN'`.

**Origin.** The rewrites are those of `setupA.search`, which replaced every word-boundary regex of `setupA` with `SEARCH` and changed nothing else. So `prod.idx` = `setupA.search` + `prod.min`'s changes for `JSON`.

## Changes against `prod.min`

| Query | `prod.min` | `prod.idx` |
|---|---|---|
| Q01 | `regexp_contains(Message, r"(?i)\benabled\b")` | `search(Message, 'enabled')` |
| Q02 | `regexp_contains(Message, r"(?i)\bsafeArrayRankMismatch\b")` | `search(Message, 'safeArrayRankMismatch')` |
| Q04 | seven `regexp_contains(<col>, r"(?i)\bInternal\b")`, the one on `Properties` over `to_json_string(Properties)`, combined with `or` | seven `search(<col>, 'Internal')`, one per column, combined with `or`; on `Properties`: `search(Properties, 'Internal', json_scope => 'JSON_KEYS_AND_VALUES')` |
| Q10 | `regexp_contains(Message, r"(?i)\bdownloaded\b")` | `search(Message, 'downloaded')` |
| Q13 | `regexp_contains(to_json_string(Properties), r"(?i)\bparquet\b")` | `search(Properties, 'parquet', json_scope => 'JSON_KEYS_AND_VALUES')` |

- Each changed query has a comment at the top. Outside the comments, only these lines differ from `prod.min`, and no `regexp_contains` is left.
- Against `setupA.search`, the differences are `prod.min`'s `JSON` lines (Q13-Q15, Q17, Q18) and the `json_scope` argument on `Properties` (Q04, Q13).
- `search` uses `LOG_ANALYZER` with its defaults, the analyzer of the indexes; `json_scope` doesn't change the analyzer. An index is used only when the analyzer and its options match.
- **Q04's form:** one `search` per column, as `setupA.search` does, i.e. a one-to-one rewrite. One `search` over the seven columns (`setupA.search.2`) costs the same.
- **Whole `Properties` searched:** `json_scope => 'JSON_KEYS_AND_VALUES'` instead of the default `'JSON_VALUES'`, to stay close to the ADX semantics. See "Semantics".

## Which filters can use the index

Eligible for the index (BigQuery documentation, "Search indexed data"): `SEARCH`; `=`, `IN`, `LIKE 'prefix%'`, `STARTS_WITH`, `ENDS_WITH` with string literals; with `LOG_ANALYZER` also under `LOWER`/`UPPER`. Per query:

| Filter | Queries | In `prod.idx` |
|---|---|---|
| term search (`has`) | Q01, Q02, Q10 (`Message`), Q04 (all seven columns), Q13 (`Properties`) | **rewritten** to `search` (the regex is not eligible: `UNSUPPORTED_SEARCH_PATTERN`) |
| `col = 'literal'`, `col in ('literal', ...)` | `Level`: Q01, Q02, Q07, Q11, Q12, Q16; `ClientRequestId`: Q05; `Source`: Q06, Q10, Q13, Q15, Q17-Q19; `Component`: Q14 | eligible as written; unchanged |
| `starts_with(lower(col), 'literal')` | `Source`: Q03; `Message`: Q07, Q13, Q15, Q17-Q19 | eligible as written, per the documentation; for `Message`, the job records confirm it (reason `ESTIMATED_PERFORMANCE_GAIN_TOO_LOW`, not `UNSUPPORTED_SEARCH_PATTERN`); unchanged |
| `strpos(lower(Message), 'ponse') > 0` (ADX `contains`) | Q03 | **not eligible**, and no equivalent rewrite: `contains` matches any substring, the index holds tokens; unchanged |
| `Node in (select Node from ...)` | Q11, Q15 | **not eligible** (values from a subquery, not literals); replacing the subquery with literals would change the query; unchanged |
| time windows (`Timestamp between ...`) | all but Q02, Q05 | ranges; `Timestamp` isn't indexed (only `=`/`IN` could use a timestamp index); the partitions prune, as in `prod.min` |
| joins (`ClientRequestId`, `Path`) | Q17-Q19 | not filters with literals; unchanged |

Whether BigQuery uses the index is its decision per query. The client logs it per job (`index_usage_mode`, `index_unused_reasons`).

## Semantics

Same as `prod.min`, with the deviations of `SEARCH` replacing those of the regex (as in `setupA.search`):

- **`has` with `SEARCH` and `LOG_ANALYZER`** (Q01, Q02, Q04, Q10, Q13). KQL's `has` matches whole terms, terms being "maximal sequences of alphanumeric characters", case-insensitively. `LOG_ANALYZER` splits at a fixed list of delimiters and lower-cases ASCII letters only. All five search terms are single tokens. Differences:
  - `#`, `^`, `~` and the backtick are term boundaries in KQL but not delimiters in `LOG_ANALYZER`: `search(Message, 'enabled')` misses `foo#enabled`.
  - URL-encoded sequences such as `%20` are delimiters in `LOG_ANALYZER` but not in KQL: in `foo%20enabled`, `SEARCH` finds `enabled`, KQL sees `20enabled`.
  - `_` is a delimiter, as KQL presumably treats it, so `SEARCH` is closer to KQL than `\b`, for which `_` is a word character.
  - Non-ASCII letters aren't lower-cased by `LOG_ANALYZER`; KQL's treatment isn't checked.
- **`SEARCH` on `Properties` as `JSON`** (Q04, Q13). `prod.min`'s regex reads the whole text, `to_json_string(Properties)`, keys included. To keep that, `search` gets `json_scope => 'JSON_KEYS_AND_VALUES'`: "The JSON keys and values are searched" (BigQuery documentation, search functions). The default, `'JSON_VALUES'`, would search the values only.
  - The keys in the data are `OriginalSize`, `compressedSize`, `downloadDuration`, `size`, `rowCount`, `format`, `cpuTime`, `duration`, and the wrapper key `array`. With keys searched, the wrapper adds the term `array` to the URL lists, as in `prod.min`. Neither `internal` nor `parquet` is a key.
  - Against the text, punctuation (quotes, colons, braces, commas) is a delimiter of `LOG_ANALYZER` anyway, so for word terms the keys and values hold the same tokens as the whole text.
  - Whether numbers (sizes, counts, durations) count as searched values is not documented. For the word terms of Q04 and Q13 it doesn't matter.
  - **Index use: observed, not documented.** The search-index pages don't mention `json_scope`; they say "any nested subfield that matches one of the specified data types is indexed", i.e. the string values. The job records show the index as used for Q04 and Q13.
  - The alternative `search(to_json_string(Properties), ...)` would search the literal text, but the index certainly can't serve it, as the index is on the column, not on a function of it.
- **Missing values** (Q04, Q13). A NULL column makes its `search` NULL or FALSE; in `where` and in Q04's `or`, the result is the same as with the regex: a row passes if one column contains the term.
