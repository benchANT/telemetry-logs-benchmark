# setupA.token.ci

`setupA.token` with `hasTokenCaseInsensitive` instead of `hasAnyTokens(lower(...))`, for a comparison of the term-search forms. It avoids the copy of each value made by `lower()`, but, according to the ClickHouse documentation, `hasTokenCaseInsensitive` "always run[s] as a full row scan even on text-indexed columns", so it is no basis for a text index.

## Changes against setupA.token

Each `hasAnyTokens(lower(<col>), '<term>')` became `hasTokenCaseInsensitive(<col>, '<term>')`:

| Query | Column(s) | Term |
|---|---|---|
| Q01 | `Message` | `enabled` |
| Q02 | `Message` | `safearrayrankmismatch` |
| Q04 | `Source`, `Node`, `Level`, `Component`, `ClientRequestId`, `Message`, `Properties` | `internal` |
| Q10 | `Message` | `downloaded` |
| Q13 | `Properties` | `parquet` |

All other queries are identical to setupA.token.

## Semantics

The documentation of `hasTokenCaseInsensitive` does not name its tokenizer. In the source code of ClickHouse 26.8, it splits the value like `splitByNonAlpha`: at every ASCII character that is not a letter or a digit, the underscore included. The semantics therefore equal those of setupA.token.
