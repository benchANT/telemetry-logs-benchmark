# prod.idx

`prod.min` rewritten so that the queries can use the indexes (for example a term-search function instead of a regular expression), without any other tuning. Five term searches, nine prefix filters and one substring search are rewritten.

It runs on the two tables of `prod.min`, which are the same apart from their indexes:

| Index | Expression | Type | First configuration | Second configuration |
|---|---|---|:---:|:---:|
| `idx_message_lower` | `lower(Message)` | text (`splitByNonAlpha`) | ✓ | ✓ |
| `idx_properties_lower` | `lower(toString(Properties))` | text (`splitByNonAlpha`) | ✓ | ✓ |
| `idx_source`, `idx_node`, `idx_level`, `idx_component`, `idx_clientrequestid` | the plain column (case-sensitive, as KQL's `==` and `in`) | text (`splitByNonAlpha`) | ✓ | |
| `idx_timestamp_minmax` | `Timestamp` | `minmax` | | ✓ |
| `idx_source_set` | `Source` | `set(0)` | | ✓ |
| `idx_level_set` | `Level` | `set(0)` | | ✓ |
| `idx_clientrequestid_bf` | `ClientRequestId` | `bloom_filter(0.001)` | | ✓ |

- The text indexes have one index granule per part (`GRANULARITY 100000000`); the other indexes have one entry per granule (`GRANULARITY 1`).
- **First configuration:** `production_json_idx.logs` (`schema_17.sql`).
- **Second configuration:** `production_json_dataidx.logs` (`schema_18.sql`).

**Origin.**

- **Term searches:** those of `setupA.token`, which replaced every word-boundary regex of `setupA` with `hasAnyTokens(lower(<column>), '<term>')`, written for a text index on `lower(...)`, and changed nothing else. Outside the comments, Q01, Q02 and Q10 are byte-identical to `setupA.token`; Q04 differs only in `toString(Properties)`.
- **Prefix filters on `Message`:** `startsWithCaseInsensitiveUTF8(Message, 'X')` becomes `startsWith(lower(Message), 'x')`, so that the expression matches `idx_message_lower`.
- **Q03's `contains`:** `positionCaseInsensitiveUTF8(Message, 'PONSE') > 0` becomes `lower(Message) like '%ponse%'`, a form the text index documentation lists for `splitByNonAlpha`.

So `prod.idx` = `setupA.token` + `prod.min`'s changes for `JSON` + the prefix filters + Q03's `contains`. An index on an expression is used only when the query contains the same expression (ClickHouse documentation of text indexes).

## Changes against prod.min

| Query | `prod.min` | `prod.idx` |
|---|---|---|
| Q01 | `match(Message, '(?i)\\benabled\\b')` | `hasAnyTokens(lower(Message), 'enabled')` |
| Q02 | `match(Message, '(?i)\\bsafeArrayRankMismatch\\b')` | `hasAnyTokens(lower(Message), 'safearrayrankmismatch')` |
| Q03 | `positionCaseInsensitiveUTF8(Message, 'PONSE') > 0` | `lower(Message) like '%ponse%'` |
| Q04 | seven `match(<col>, '(?i)\\bInternal\\b')`, the one on `Properties` over `toString(Properties)` | seven `hasAnyTokens(lower(<col>), 'internal')`, the one on `Properties` over `lower(toString(Properties))` |
| Q07 | `startsWithCaseInsensitiveUTF8(Message, 'exception')` | `startsWith(lower(Message), 'exception')` |
| Q10 | `match(Message, '(?i)\\bdownloaded\\b')` | `hasAnyTokens(lower(Message), 'downloaded')` |
| Q13 | `startsWithCaseInsensitiveUTF8(Message, 'IngestionCompletionEvent')`; `match(toString(Properties), '(?i)\\bparquet\\b')` | `startsWith(lower(Message), 'ingestioncompletionevent')`; `hasAnyTokens(lower(toString(Properties)), 'parquet')` |
| Q15 | `startsWithCaseInsensitiveUTF8(Message, 'IngestionCompletionEvent')` | `startsWith(lower(Message), 'ingestioncompletionevent')` |
| Q17, Q18 | `startsWithCaseInsensitiveUTF8(Message, '$$IngestionCommand')`; `startsWithCaseInsensitiveUTF8(l.Message, 'IngestionCompletionEvent')` | `startsWith(lower(Message), '$$ingestioncommand')`; `startsWith(lower(l.Message), 'ingestioncompletionevent')` |
| Q19 | `startsWithCaseInsensitiveUTF8(Message, 'Downloading file path:')`; `startsWithCaseInsensitiveUTF8(Message, 'IngestionCompletionEvent')` | `startsWith(lower(Message), 'downloading file path:')`; `startsWith(lower(Message), 'ingestioncompletionevent')` |

- The search terms and prefixes are written in lower case, because `lower()` is applied to the column.
- Each changed query has a comment at the top. Outside the comments, only these lines differ from `prod.min`; Q05, Q06, Q08, Q09, Q11, Q12, Q14 and Q16 are byte-identical.
- The only case-insensitive UTF-8 function left is Q03's `startsWithCaseInsensitiveUTF8(Source, 'im')`, and no `match` is left.

## Semantics

Same as `prod.min`, with these differences:

- **`has` with `hasAnyTokens(lower(...))`** (Q01, Q02, Q04, Q10, Q13), as in `setupA.token` (see its README). Without an index, `hasAnyTokens` splits the value with `splitByNonAlpha`, which separates tokens at every ASCII character that is not a letter or a digit, the underscore included (source code of ClickHouse 26.8). The word boundary `\b` of `prod.min` counts the underscore as part of a word, so the two forms differ for a term next to an underscore; read literally, KQL's definition of a term splits at the underscore as well. The index uses the same tokenizer, so the direct read gives the same answer. `lower()` converts ASCII letters only. With a single search term, `hasAnyTokens` and `hasAllTokens` are the same.
  - On `Properties`, the search runs on the same text as in `prod.min`, `toString(Properties)`, with its differences from the text in the files.
- **`startswith` with `startsWith(lower(Message), ...)`** (Q07, Q13, Q15, Q17–Q19). `lower()` converts ASCII letters only, where `startsWithCaseInsensitiveUTF8` folds case beyond ASCII. KQL's case-insensitive operators are documented as ASCII-only, so the new form is at least as close to KQL. A difference would need a non-ASCII letter at the start of a message that folds to an ASCII letter of the prefix; none is expected. `$`, the space and `:` are unaffected by `lower()`. The case-sensitive `extract` of Q17/Q18 and the `extract` of Q19 are unchanged.
- **`contains` with `lower(Message) like '%ponse%'`** (Q03). KQL's `contains` is a case-insensitive substring search. `like`'s `%` is "an arbitrary number of arbitrary characters (including zero characters)", and "for `LIKE` expressions of the form `%needle%`, the function is as fast as the `position` function", i.e. a substring search (ClickHouse documentation of string search functions). `ponse` contains none of the wildcards `%`, `_` and `\`. As for the prefix filters, `lower()` converts ASCII letters only, where `positionCaseInsensitiveUTF8` folds case beyond ASCII.
  - With the index: `ponse` consists of letters only, so every occurrence lies inside one token of `splitByNonAlpha`, and the dictionary scan (all tokens containing `ponse`) finds the same rows as the substring search.
