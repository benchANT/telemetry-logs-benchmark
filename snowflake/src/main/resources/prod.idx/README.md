# prod.idx

`prod.min` with the five KQL `has` filters as `SEARCH` calls with the default analyzer, the analyzer of the `FULL_TEXT` access paths (`DEFAULT_ANALYZER`). It is the query version of a user who knows that only `SEARCH` can use a `FULL_TEXT` access path; apart from these five filters, it changes nothing.

**Origin.**
- The `SEARCH` forms are those of the `.search` sets. Q04 is byte-identical to Q04 of `setupB.search`.
- The `.search` sets are built on the tuned `.tweaked` sets, so `prod.idx` takes only these five lines from them. Everything else stays as in `prod.min`. For example, Q01 keeps the `Collate(Level, '')` of `setupA.fix`, which `.tweaked` had dropped.

`prod.idx` runs on the same three tables as `prod.min` (see "Tables" in `prod.min`): `production_variant` (no index), `production_variant_full_text` (search optimization on all text columns) and `production_variant_dataidx` (data-driven search optimization).

## Changes against `prod.min` (5 queries)

| Query | `prod.min` | `prod.idx` |
|---|---|---|
| Q01 | `regexp_like(Message, '.*\benabled\b.*', 'is')` | `search(Message, 'enabled')` |
| Q02 | `regexp_like(Message, '.*\bSafeArrayRankMismatch\b.*', 'is')` | `search(Message, 'safeArrayRankMismatch')` |
| Q04 | seven `regexp_like(<col>, '.*\bInternal\b.*', 'is')` joined with `or`, the one on `Properties` over `Properties::string` | `search((Source, Node, Level, Component, ClientRequestId, Message, Properties), 'Internal')` |
| Q10 | `regexp_like(Message, '.*\bDownloaded\b.*', 'is')` | `search(Message, 'downloaded')` |
| Q13 | `regexp_like(Properties::string, '.*\bparquet\b.*', 'is')` | `search(Properties, 'parquet')` |

- Regex patterns are shown as the regex itself; in the SQL files, backslashes are doubled.
- The other 14 queries are byte-identical to `prod.min`, and so are the other lines of the five. The files have CR LF line ends.

## Which filters can use an index

According to the Snowflake documentation of `SEARCH` and of search optimization for text queries:
- a `FULL_TEXT` access path serves `SEARCH` only if its analyzer is the one of the call;
- and only if it covers every column the call searches.

| Filter | Queries | All text columns (`FULL_TEXT` on all seven text columns) | Data-driven (`EQUALITY(Source, ClientRequestId)`, `FULL_TEXT(Message, Properties)`) |
|---|---|---|---|
| `SEARCH` on `Message` | Q01, Q02, Q10 | covered | covered |
| `SEARCH` on `Properties` | Q13 | covered | covered |
| `SEARCH` over all seven columns | Q04 | covered | not covered |
| `=`, `IN` on `Source`, `ClientRequestId` | Q05, Q06, Q10, Q13, Q15, Q17-Q19 | as in `prod.min` (`FULL_TEXT`; not documented) | as in `prod.min` (`EQUALITY`) |

## Semantics

Same as `prod.min`, with this difference: **KQL `has` is expressed with `SEARCH`** instead of a word-boundary regex.

- **How `SEARCH` matches.** With the default analyzer, `SEARCH` splits the text at whitespace and at ``[ ] ; < > ( ) { } | ! , ' " * & ? + / : = @ . - $ % \ _``, and matches case-insensitively.
  - It agrees with KQL `has` (term = maximal alphanumeric run), except where a term touches a non-alphanumeric character that isn't a delimiter (`#`, `^`, `~`, the backtick, non-ASCII punctuation).
  - Unlike the `\b` regex, it also splits at `_`.
- **Data check.** In each query's scope, `SEARCH` and an exact emulation of KQL `has` select the same rows:
  - for all five queries on the text table;
  - for Q04 and Q13 also on a `VARIANT` table.
- **`SEARCH` on `VARIANT`** (Q04, Q13): "VARIANT, ARRAY, and OBJECT data is converted to text for searching" (Snowflake documentation of `SEARCH`). Whether object keys are searched as well isn't documented; neither `Internal` nor `parquet` is a key.
- **Several columns** (Q04): `SEARCH` returns TRUE as soon as one column contains the term. It returns NULL when none does and at least one column is NULL, which acts as false in a `where` clause; that is the same result as the seven `regexp_like` joined with `or`.
