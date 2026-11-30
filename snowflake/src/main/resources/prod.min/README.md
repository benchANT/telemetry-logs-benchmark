# prod.min

`setupA.fix`, changed only where the `VARIANT` column of the query-unaware table requires it, plus the two semantic corrections of `setupA.fix.2`. It is the query version of a user who ports the queries without regard to the index; `prod.idx` adapts it to the `FULL_TEXT` access path.

Two kinds of changes:

- **For the `VARIANT` column**, taken from `setupB.fix`: no `PARSE_JSON` at query time, and `Properties::string` where a regex needs text. The trailing comma in `setupB.fix`'s Q13 was removed.
- **The two semantic corrections of `setupA.fix.2`**: the general duration parser (Q13, Q14, Q15) and the anchoring of KQL `parse` (Q07, Q17, Q18). On our data, they change no result.

The set is not based on `setupB.search` or `setupB.tweaked`: they derive from the tuned `.tweaked` sets.

## Tables

All three tables hold the same rows. The query-unaware table `production_variant` is loaded from the stage in the order of the files:
- `Properties` is `VARIANT`, filled with `PARSE_JSON($8)` in the `COPY`;
- the durations stay text inside it;
- an empty value is SQL NULL;
- no clustering key.

The two tables with search optimization are zero-copy clones of it.

| Setup | Database (scripts) | Search optimization |
|---|---|---|
| no index | `production_variant` (`schema_23.sql`, `ingest_23.sql`) | none |
| all text columns | `production_variant_full_text` (`schema_24.sql`) | `FULL_TEXT(Source, Node, Level, Component, ClientRequestId, Message, Properties)`, `DEFAULT_ANALYZER` |
| data-driven | `production_variant_dataidx` (`schema_25.sql`) | `EQUALITY(Source, ClientRequestId)`, `FULL_TEXT(Message, Properties)`, `DEFAULT_ANALYZER` |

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
- The general parser and its probe on literals: `setupA.fix.2`, "The general duration parser".
- The other 12 queries are byte-identical to `setupA.fix`. The files have CR LF line ends, as `setupA.fix`.

## Semantics

Same as `setupA.fix` (including its known deviations from ADX) with the corrections of `setupA.fix.2`, and these differences:

- **Field reads (Q13-Q15, Q17, Q18).** `JProperties:x` reads the field from the stored `VARIANT`, without parsing at query time. The stored values equal those of `TRY_PARSE_JSON` on the text tables (checks after the load: the same counts of objects, arrays and NULLs, the same eight keys with one type each).
- **Durations (Q13-Q15)** are text inside the `VARIANT`. `::string` gives that text, and the general parser reads it as in `setupA.fix.2`: any number of days, the fraction truncated to microseconds, NULL for anything else.
- **Term searches over `Properties` (Q04, Q13)** run on `Properties::string`, the JSON text of the stored value, not the text in the files.
  - The text form of an array has double quotes instead of the files' single quotes.
  - Key order and spacing of the objects weren't checked.
  - Neither moves the word boundaries of a whole-word search for `Internal` or `parquet`.
- **Empty `Properties`** are SQL NULL, as in the text tables. `regexp_like` on NULL is NULL, which acts as false in a `where` clause, as before.
- **Q04's output:** `select *` returns `Properties` as `VARIANT`. On our data, it is NULL in all 24 result rows, so the different print form of `VARIANT` values isn't exercised by this result.

## Indexes

`prod.min` isn't written for the indexes, but some of its filters can use them:

- **`=` and `IN` on `Source`** (Q06, Q10, Q13, Q15, Q17-Q19) **and on `ClientRequestId`** (Q05): in the data-driven setup, `EQUALITY(Source, ClientRequestId)` serves them, the documented case. In the setup on all text columns, `FULL_TEXT` served them too, which the documentation doesn't describe ("only `SEARCH` and `SEARCH_IP`").
- **The regexes on `Message` and `Properties`** can't use `FULL_TEXT`, which serves only `SEARCH`.
- **`Level`, `Component`, `Node in (select ...)`:** no access path in the data-driven setup. In the setup on all text columns, the `FULL_TEXT` path on `Level` and `Component` didn't prune.
- **Time windows:** pruned by the min/max metadata of the micro-partitions in all three tables, because the load keeps the order of the files (one file per source and hour).
