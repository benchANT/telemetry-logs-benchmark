# setupA.search

`setupA.tweaked` with the five KQL `has` filters expressed with Snowflake's `SEARCH` function instead of word-boundary regular expressions. The set runs on tables with `Properties` as `VARCHAR` and query-time `PARSE_JSON`, with and without search optimization (see "Associated files" below).

## Changes vs setupA.tweaked (5 queries)

Regex patterns are shown as the regex itself; in the SQL files, backslashes are doubled inside the string literals.

| Query | setupA.tweaked | setupA.search |
|---|---|---|
| Q01 | `regexp_like(Message, '.*\benabled\b.*', 'is')` | `search(Message, 'enabled')` |
| Q02 | `regexp_like(Message, '.*\bSafeArrayRankMismatch\b.*', 'is')` | `search(Message, 'safeArrayRankMismatch')` |
| Q04 | seven OR-ed regexps, one per column | `search((Source, Node, Level, Component, ClientRequestId, Message, Properties), 'Internal')` |
| Q10 | `regexp_like(Message, '.*\bDownloaded\b.*', 'is')` | `search(Message, 'downloaded')` |
| Q13 | `regexp_like(Properties, '.*\bparquet\b.*', 'is')` | `search(Properties, 'parquet')` |

All other queries are byte-identical to setupA.tweaked. The search terms use the spelling of the ADX originals; `SEARCH` is case-insensitive.

## Semantics

KQL `has` is a case-insensitive whole-term match, a term being a maximal run of alphanumeric characters. `SEARCH` with the default analyzer (`DEFAULT_ANALYZER`, default search mode `OR`; every search string here is a single token) splits the text at whitespace and at the characters ``[ ] ; < > ( ) { } | ! , ' " * & ? + / : = @ . - $ % \ _`` and matches case-insensitively (Snowflake documentation). The two therefore agree except where the term touches a non-alphanumeric character that isn't a delimiter, such as `#`, `^`, `~`, the backtick or non-ASCII punctuation: KQL splits there, `SEARCH` doesn't. Unlike the `\b` regex of setupA.fix, `SEARCH` splits at `_`, as KQL presumably does.

- Q04: `SEARCH` covers the seven text columns, like setupA.fix; `Timestamp` isn't searched in either. How `SEARCH` treats a NULL in one of several columns isn't documented; on our data, it returns TRUE as soon as one column contains the term, and NULL when none does and at least one column is NULL. In a WHERE clause NULL acts like FALSE, so the result equals that of the OR-ed regular expressions.
- Q13: `Properties` is VARCHAR here, so `SEARCH` sees the same JSON text as the regex of setupA.fix.

## Search optimization

`SEARCH` can only use a `FULL_TEXT` search access path that covers all searched columns, with the same analyzer as the `SEARCH` call (here the default). Search optimization for the whole table doesn't set up such a path. The clones with search optimization (`schema_14.sql`, `schema_20.sql`, `schema_21.sql`) therefore add `FULL_TEXT` on the seven text columns, for Q01, Q02, Q04, Q10 and Q13, and `EQUALITY(ClientRequestId)` for the `IN` list of Q05. Search optimization requires Enterprise Edition or higher. Whether a query uses an access path is decided at run time; the query profile shows it as "Search Optimization Access".

## Associated files

| File | Purpose |
|---|---|
| `schema_08.sql`, `ingest_08.sql` | setupA table: `Properties` as `VARCHAR`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `schema_13.sql` | zero-copy clone of the setupA table, without search optimization |
| `schema_14.sql` | zero-copy clone of the setupA table, with `EQUALITY(ClientRequestId)` and `FULL_TEXT` on the seven text columns |
| `schema_20.sql` | zero-copy clone of the table without a clustering key (`schema_01.sql`, `ingest_01.sql`), with the same search optimization as `schema_14.sql` |
| `schema_21.sql` | as `schema_20.sql`, plus `EQUALITY(Source)` |
