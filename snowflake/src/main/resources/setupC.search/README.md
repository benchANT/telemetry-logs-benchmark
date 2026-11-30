# setupC.search

`setupC.tweaked` with the five KQL `has` filters expressed with Snowflake's `SEARCH` function instead of word-boundary regular expressions. The set runs on tables with `Properties` as `VARIANT` and the durations converted to integer microseconds at ingestion, with and without search optimization (see "Associated files" below).

## Changes vs setupC.tweaked (5 queries)

Regex patterns are shown as the regex itself; in the SQL files, backslashes are doubled inside the string literals.

| Query | setupC.tweaked | setupC.search |
|---|---|---|
| Q01 | `regexp_like(Message, '.*\benabled\b.*', 'is')` | `search(Message, 'enabled')` |
| Q02 | `regexp_like(Message, '.*\bSafeArrayRankMismatch\b.*', 'is')` | `search(Message, 'safeArrayRankMismatch')` |
| Q04 | seven OR-ed regexps, one per column (`Properties::string`) | `search((Source, Node, Level, Component, ClientRequestId, Message, Properties), 'Internal')` |
| Q10 | `regexp_like(Message, '.*\bDownloaded\b.*', 'is')` | `search(Message, 'downloaded')` |
| Q13 | `regexp_like(Properties::string, '.*\bparquet\b.*', 'is')` | `search(Properties, 'parquet')` |

All other queries are byte-identical to setupC.tweaked. The search terms use the spelling of the ADX originals; `SEARCH` is case-insensitive.

## Semantics

KQL `has` is a case-insensitive whole-term match, a term being a maximal run of alphanumeric characters. `SEARCH` with the default analyzer (`DEFAULT_ANALYZER`, default search mode `OR`; every search string here is a single token) splits the text at whitespace and at the characters ``[ ] ; < > ( ) { } | ! , ' " * & ? + / : = @ . - $ % \ _`` and matches case-insensitively (Snowflake documentation). The two therefore agree except where the term touches a non-alphanumeric character that isn't a delimiter, such as `#`, `^`, `~`, the backtick or non-ASCII punctuation: KQL splits there, `SEARCH` doesn't. Unlike the `\b` regex of setupC.fix, `SEARCH` splits at `_`, as KQL presumably does.

- Q04: `SEARCH` covers the seven text columns, like setupC.fix; `Timestamp` isn't searched in either. How `SEARCH` treats a NULL in one of several columns isn't documented; on our data, it returns TRUE as soon as one column contains the term, and NULL when none does and at least one column is NULL. In a WHERE clause NULL acts like FALSE, so the result equals that of the OR-ed regular expressions.
- Q04, Q13: `Properties` is VARIANT. Per the Snowflake documentation, `SEARCH` converts VARIANT data to text for searching; whether object keys are searched as well isn't documented. setupC.fix searches `Properties::string`, which includes the keys. On our data, both select the same rows.

## Search optimization

`SEARCH` can only use a `FULL_TEXT` search access path that covers all searched columns, with the same analyzer as the `SEARCH` call (here the default). Search optimization for the whole table doesn't set up such a path. The clone with search optimization (`schema_18.sql`) therefore adds `FULL_TEXT` on the seven text columns, for Q01, Q02, Q04, Q10 and Q13, and `EQUALITY(ClientRequestId)` for the `IN` list of Q05. Search optimization requires Enterprise Edition or higher. Whether a query uses an access path is decided at run time; the query profile shows it as "Search Optimization Access".

## Associated files

| File | Purpose |
|---|---|
| `schema_11.sql` | setupC table: `Properties` as `VARIANT`, `CLUSTER BY (DATE_TRUNC('day', timestamp), level, source, DATE_TRUNC('hour', timestamp))` |
| `ingest_11.sql` | fills it from the base table in time order, with `TRY_PARSE_JSON` and the conversion of the time strings to integer microseconds (`OBJECT_INSERT` with `update_flag=true`, `COALESCE` fallback) |
| `schema_12.sql`, `ingest_12.sql` | second setupC table: same table definition in a second database, filled from the setupC table in time order |
| `schema_18.sql` | zero-copy clone of the second setupC table, with `EQUALITY(ClientRequestId)` and `FULL_TEXT` on the seven text columns |
