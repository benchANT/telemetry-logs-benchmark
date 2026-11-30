# setupA.search

`setupA` with every KQL `has` filter written with BigQuery's `SEARCH` function instead of the word-boundary regex `regexp_contains(col, r"(?i)\bterm\b")`. Runs, like `setupA`, against any dataset with a table `logs`; with a search index on `Message` and `ClientRequestId` (`schema_10.sql`), Q01, Q02 and Q10 can use the index.

## Changes against `setupA`

| Query | `setupA` | `setupA.search` |
|---|---|---|
| Q01 | `regexp_contains(Message, r"(?i)\benabled\b")` | `search(Message, 'enabled')` |
| Q02 | `regexp_contains(Message, r"(?i)\bsafeArrayRankMismatch\b")` | `search(Message, 'safeArrayRankMismatch')` |
| Q04 | seven `regexp_contains(<col>, r"(?i)\bInternal\b")`, one per text column, combined with `or` | seven `search(<col>, 'Internal')`, one per column, combined with `or` (`Source`, `Node`, `Level`, `Component`, `ClientRequestId`, `Message`, `Properties`) |
| Q10 | `regexp_contains(Message, r"(?i)\bdownloaded\b")` | `search(Message, 'downloaded')` |
| Q13 | `regexp_contains(Properties, r"(?i)\bparquet\b")` | `search(Properties, 'parquet')` |

All other queries, and everything else in these five, are byte-identical to `setupA`. The search terms are spelled as in the ADX originals.

So the mapping table of `setupA` applies, with these rows changed:

| ADX | BigQuery | Queries |
|---|---|---|
| `has 'term'` | `search(col, 'term')` with the default analyzer `LOG_ANALYZER` and its default options | Q01, Q02, Q04, Q10, Q13 |
| `* has 'term'` | `search(col, 'term')` on every text column, combined with `or`; `Timestamp` left out, as in `setupA` | Q04 |

## Index use

`SEARCH` works with and without an index ("Although the `SEARCH` function works for tables that aren't indexed"). An index is used only when `SEARCH` names the same analyzer and analyzer options as the index; the index of `schema_10.sql` uses `LOG_ANALYZER` with its defaults, as `search(col, 'term')` without further arguments does. Hence, presumably:

- Q01, Q02, Q10: can use the index (`Message`).
- Q04: `or` across columns of which five have no index (`Source`, `Node`, `Level`, `Component`, `Properties`); presumably not pruned by the index.
- Q13: `Properties` has no index.

## Known deviations from ADX

The deviations listed for `setupA` apply, except the first one (`has` with `\b`), which this one replaces:

- **`has` with `SEARCH` and `LOG_ANALYZER`** (Q01, Q02, Q04, Q10, Q13). KQL's `has` matches whole terms, terms being "maximal sequences of alphanumeric characters", case-insensitively. `LOG_ANALYZER` splits the text at a fixed list of delimiters instead: `[ ] < > ( ) { } | ! ; , ' " * & ? + / : = @ . - $ % \ _`, line breaks, tab, whitespace and URL-encoded sequences such as `%20`, `%3A`, `%2C`, `%0A`; it lower-cases ASCII letters only ("An uppercase letter in a term is made lowercase, but ASCII values greater than 127 are kept as is"), in the data and in the search term. All five search terms are single tokens. Differences:
  - ASCII punctuation that is a term boundary in KQL but no delimiter in `LOG_ANALYZER`: `#`, `^`, `~` and the backtick. `search(Message, 'enabled')` misses `foo#enabled`, which `has 'enabled'` finds.
  - URL-encoded sequences are delimiters in `LOG_ANALYZER` but not in KQL: in `foo%20enabled`, KQL sees the term `20enabled`, `SEARCH` the token `enabled`. Here `SEARCH` finds rows that `has` doesn't.
  - `_` is a delimiter, as KQL presumably treats it (see `setupA`), so `SEARCH` is closer to KQL than `setupA`'s `\b`, for which `_` is a word character (`is_enabled`: `has 'enabled'` true, `\benabled\b` false, `SEARCH` true).
  - Non-ASCII characters: `LOG_ANALYZER` doesn't lower-case them; whether KQL counts them as alphanumeric isn't checked.
  - The default delimiters are kept; a custom delimiter list is not used.
- **`Properties` searched as JSON text** (Q04, Q13). `Properties` is `STRING`, so `SEARCH` tokenizes the JSON text as loaded, as the regex of `setupA` reads it; quotes and colons around a value are delimiters.
- **Missing values** (Q04). A NULL column makes its `search` NULL or FALSE (not checked which). Either way the `or` and `where` give the same result as `setupA`'s regexes: a row passes if one column contains the term.

How many rows these differences touch in each query's scope isn't counted row by row.
