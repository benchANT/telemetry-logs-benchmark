# setupA.token

`setupA` with KQL's `has` (whole-term search) expressed with ClickHouse's token function `hasAnyTokens` instead of a regular expression. The set is the baseline for the text index on `Message`: the same queries are correct with and without a text index.

## Changes against setupA

| Query | setupA | setupA.token |
|---|---|---|
| Q01 | `match(Message, '(?i)\\benabled\\b')` | `hasAnyTokens(lower(Message), 'enabled')` |
| Q02 | `match(Message, '(?i)\\bsafeArrayRankMismatch\\b')` | `hasAnyTokens(lower(Message), 'safearrayrankmismatch')` |
| Q04 | `match(<col>, '(?i)\\bInternal\\b')` on 7 columns | `hasAnyTokens(lower(<col>), 'internal')` on the same 7 columns |
| Q10 | `match(Message, '(?i)\\bdownloaded\\b')` | `hasAnyTokens(lower(Message), 'downloaded')` |
| Q13 | `match(Properties, '(?i)\\bparquet\\b')` | `hasAnyTokens(lower(Properties), 'parquet')` |

All other queries are identical to setupA. The search terms are written in lower case, because `lower()` is applied to the column.

## Semantics

- **Tokens.** Without a text index, `hasAnyTokens` splits the value with the tokenizer `splitByNonAlpha`, which separates tokens at every ASCII character that is not a letter or a digit, the underscore included (source code of ClickHouse 26.8). The word boundary `\b` of setupA counts the underscore as part of a word, so the two forms differ for a term next to an underscore. KQL defines a term as a maximal sequence of alphanumeric characters; read literally, this splits at the underscore as well, so the token form is the closer one to KQL.
- **Case.** `lower()` makes the search case-insensitive independently of any index (KQL `has` is case-insensitive). `lower()` converts ASCII letters only.
- **Single search term.** With one token as needle, `hasAnyTokens` and `hasAllTokens` behave identically.

## Not replaced

- `contains` (Q03, `PONSE`): a substring inside a token (`response`), not a token.
- `startswith` (Q03, Q07, Q13, Q15, Q17–Q19): a prefix test, not a token test (a message starting with `IngestionCompletionEventX` passes `startswith` but contains no token `IngestionCompletionEvent`).
- `parse`, `==`, `in`, aggregations.

## Text index

According to the ClickHouse documentation of text indexes, a text index can be defined on an expression, for example `INDEX idx lower(Message) TYPE text(tokenizer = 'splitByNonAlpha')`, and it is used when the query contains the same expression. The expressions `lower(Message)` and `lower(Properties)` of this set are written for such an index. `hasTokenCaseInsensitive` was not used: according to the documentation it always scans all rows, even on text-indexed columns.
