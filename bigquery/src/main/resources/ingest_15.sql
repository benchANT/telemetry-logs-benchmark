-- Fills cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs (schema_15.sql) from the table of
-- schema_11.sql (cluster_level_source_timestamp_idx_clientrequestid_noop.logs), one INSERT ... SELECT per day
-- (2014-03-08 .. 2014-03-16), with Properties converted from STRING to JSON; all other columns are copied unchanged.
-- Why not LOAD DATA: about 0.04% of the values are Python-style lists of blob URLs in single quotes
-- (['https://...json.gz', ...]), which are not JSON, and LOAD DATA can't convert values.
-- Conversion:
--   - NULL (an empty CSV field) stays SQL NULL;
--   - a list (a text starting with '[') becomes {"array": <the text with ' replaced by ">}, a JSON object holding an
--     array of strings (all lists are bracketed, none contains a ", all are valid JSON arrays after the replacement);
--   - every other value (the JSON objects) is parsed as it is.
--   PARSE_JSON, not SAFE.PARSE_JSON: a value that is not valid JSON after this makes the statement fail, so no value is
--   changed or dropped silently.
-- The search index is defined in schema_15.sql and is created after this fill.

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  CASE
    WHEN Properties IS NULL THEN NULL
    WHEN STARTS_WITH(Properties, '[') THEN PARSE_JSON(CONCAT('{"array":', REPLACE(Properties, "'", '"'), '}'))
    ELSE PARSE_JSON(Properties)
  END
FROM cluster_level_source_timestamp_idx_clientrequestid_noop.logs
WHERE Timestamp >= TIMESTAMP '2014-03-08' AND Timestamp < TIMESTAMP '2014-03-09';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  CASE
    WHEN Properties IS NULL THEN NULL
    WHEN STARTS_WITH(Properties, '[') THEN PARSE_JSON(CONCAT('{"array":', REPLACE(Properties, "'", '"'), '}'))
    ELSE PARSE_JSON(Properties)
  END
FROM cluster_level_source_timestamp_idx_clientrequestid_noop.logs
WHERE Timestamp >= TIMESTAMP '2014-03-09' AND Timestamp < TIMESTAMP '2014-03-10';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  CASE
    WHEN Properties IS NULL THEN NULL
    WHEN STARTS_WITH(Properties, '[') THEN PARSE_JSON(CONCAT('{"array":', REPLACE(Properties, "'", '"'), '}'))
    ELSE PARSE_JSON(Properties)
  END
FROM cluster_level_source_timestamp_idx_clientrequestid_noop.logs
WHERE Timestamp >= TIMESTAMP '2014-03-10' AND Timestamp < TIMESTAMP '2014-03-11';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  CASE
    WHEN Properties IS NULL THEN NULL
    WHEN STARTS_WITH(Properties, '[') THEN PARSE_JSON(CONCAT('{"array":', REPLACE(Properties, "'", '"'), '}'))
    ELSE PARSE_JSON(Properties)
  END
FROM cluster_level_source_timestamp_idx_clientrequestid_noop.logs
WHERE Timestamp >= TIMESTAMP '2014-03-11' AND Timestamp < TIMESTAMP '2014-03-12';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  CASE
    WHEN Properties IS NULL THEN NULL
    WHEN STARTS_WITH(Properties, '[') THEN PARSE_JSON(CONCAT('{"array":', REPLACE(Properties, "'", '"'), '}'))
    ELSE PARSE_JSON(Properties)
  END
FROM cluster_level_source_timestamp_idx_clientrequestid_noop.logs
WHERE Timestamp >= TIMESTAMP '2014-03-12' AND Timestamp < TIMESTAMP '2014-03-13';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  CASE
    WHEN Properties IS NULL THEN NULL
    WHEN STARTS_WITH(Properties, '[') THEN PARSE_JSON(CONCAT('{"array":', REPLACE(Properties, "'", '"'), '}'))
    ELSE PARSE_JSON(Properties)
  END
FROM cluster_level_source_timestamp_idx_clientrequestid_noop.logs
WHERE Timestamp >= TIMESTAMP '2014-03-13' AND Timestamp < TIMESTAMP '2014-03-14';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  CASE
    WHEN Properties IS NULL THEN NULL
    WHEN STARTS_WITH(Properties, '[') THEN PARSE_JSON(CONCAT('{"array":', REPLACE(Properties, "'", '"'), '}'))
    ELSE PARSE_JSON(Properties)
  END
FROM cluster_level_source_timestamp_idx_clientrequestid_noop.logs
WHERE Timestamp >= TIMESTAMP '2014-03-14' AND Timestamp < TIMESTAMP '2014-03-15';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  CASE
    WHEN Properties IS NULL THEN NULL
    WHEN STARTS_WITH(Properties, '[') THEN PARSE_JSON(CONCAT('{"array":', REPLACE(Properties, "'", '"'), '}'))
    ELSE PARSE_JSON(Properties)
  END
FROM cluster_level_source_timestamp_idx_clientrequestid_noop.logs
WHERE Timestamp >= TIMESTAMP '2014-03-15' AND Timestamp < TIMESTAMP '2014-03-16';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  CASE
    WHEN Properties IS NULL THEN NULL
    WHEN STARTS_WITH(Properties, '[') THEN PARSE_JSON(CONCAT('{"array":', REPLACE(Properties, "'", '"'), '}'))
    ELSE PARSE_JSON(Properties)
  END
FROM cluster_level_source_timestamp_idx_clientrequestid_noop.logs
WHERE Timestamp >= TIMESTAMP '2014-03-16' AND Timestamp < TIMESTAMP '2014-03-17';
