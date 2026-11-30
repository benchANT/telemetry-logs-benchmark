-- Fills cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs (schema_16.sql) from the table of
-- schema_15.sql (cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs), one INSERT ... SELECT per day
-- (2014-03-08 .. 2014-03-16), with the durations inside Properties converted from the duration text
-- [d.]hh:mm:ss[.fffffff] to whole microseconds (INT64 in the JSON). BigQuery's LOAD DATA can't transform values, so the
-- conversion happens while the table is written. Run only after ingest_15.sql.
-- Keys: duration (Q13), downloadDuration (Q14), cpuTime (Q15). DurationUs is the queries' general duration parser
-- (setupB, setupA.tweaked.2): anchored regex [d.]hh:mm:ss[.f...] with any day count, fraction truncated to
-- microseconds, NULL for anything else; so setupC computes the same values as setupB. JSON_SET(...,
-- create_if_missing => FALSE) replaces only keys that exist ("If FALSE, only existing JSONPath values are replaced");
-- rows without the keys keep their Properties unchanged; a JSON null stays null; a duration text the parser can't read
-- becomes JSON null (the queries of setupB give NULL for it as well). Every partition is written by one statement.
-- The search index is defined in schema_16.sql and is created after this fill.

CREATE TEMP FUNCTION DurationUs(v STRING) AS (
  if(not regexp_contains(v, r'^(?:\d+\.)?\d+:\d+:\d+(?:\.\d+)?$'), null,
    (((ifnull(cast(regexp_extract(v, r'^(\d+)\.\d+:\d+:\d+(?:\.\d+)?$') as int64), 0) * 24
        + cast(regexp_extract(v, r'^(?:\d+\.)?(\d+):\d+:\d+(?:\.\d+)?$') as int64)) * 60
        + cast(regexp_extract(v, r'^(?:\d+\.)?\d+:(\d+):\d+(?:\.\d+)?$') as int64)) * 60
        + cast(regexp_extract(v, r'^(?:\d+\.)?\d+:\d+:(\d+)(?:\.\d+)?$') as int64)) * 1000000
    + cast(substr(concat(ifnull(regexp_extract(v, r'^(?:\d+\.)?\d+:\d+:\d+\.(\d+)$'), ''), '000000'), 1, 6) as int64))
);

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  JSON_SET(Properties,
    '$.duration', DurationUs(JSON_VALUE(Properties, '$.duration')),
    '$.downloadDuration', DurationUs(JSON_VALUE(Properties, '$.downloadDuration')),
    '$.cpuTime', DurationUs(JSON_VALUE(Properties, '$.cpuTime')),
    create_if_missing => FALSE)
FROM cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
WHERE Timestamp >= TIMESTAMP '2014-03-08' AND Timestamp < TIMESTAMP '2014-03-09';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  JSON_SET(Properties,
    '$.duration', DurationUs(JSON_VALUE(Properties, '$.duration')),
    '$.downloadDuration', DurationUs(JSON_VALUE(Properties, '$.downloadDuration')),
    '$.cpuTime', DurationUs(JSON_VALUE(Properties, '$.cpuTime')),
    create_if_missing => FALSE)
FROM cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
WHERE Timestamp >= TIMESTAMP '2014-03-09' AND Timestamp < TIMESTAMP '2014-03-10';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  JSON_SET(Properties,
    '$.duration', DurationUs(JSON_VALUE(Properties, '$.duration')),
    '$.downloadDuration', DurationUs(JSON_VALUE(Properties, '$.downloadDuration')),
    '$.cpuTime', DurationUs(JSON_VALUE(Properties, '$.cpuTime')),
    create_if_missing => FALSE)
FROM cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
WHERE Timestamp >= TIMESTAMP '2014-03-10' AND Timestamp < TIMESTAMP '2014-03-11';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  JSON_SET(Properties,
    '$.duration', DurationUs(JSON_VALUE(Properties, '$.duration')),
    '$.downloadDuration', DurationUs(JSON_VALUE(Properties, '$.downloadDuration')),
    '$.cpuTime', DurationUs(JSON_VALUE(Properties, '$.cpuTime')),
    create_if_missing => FALSE)
FROM cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
WHERE Timestamp >= TIMESTAMP '2014-03-11' AND Timestamp < TIMESTAMP '2014-03-12';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  JSON_SET(Properties,
    '$.duration', DurationUs(JSON_VALUE(Properties, '$.duration')),
    '$.downloadDuration', DurationUs(JSON_VALUE(Properties, '$.downloadDuration')),
    '$.cpuTime', DurationUs(JSON_VALUE(Properties, '$.cpuTime')),
    create_if_missing => FALSE)
FROM cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
WHERE Timestamp >= TIMESTAMP '2014-03-12' AND Timestamp < TIMESTAMP '2014-03-13';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  JSON_SET(Properties,
    '$.duration', DurationUs(JSON_VALUE(Properties, '$.duration')),
    '$.downloadDuration', DurationUs(JSON_VALUE(Properties, '$.downloadDuration')),
    '$.cpuTime', DurationUs(JSON_VALUE(Properties, '$.cpuTime')),
    create_if_missing => FALSE)
FROM cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
WHERE Timestamp >= TIMESTAMP '2014-03-13' AND Timestamp < TIMESTAMP '2014-03-14';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  JSON_SET(Properties,
    '$.duration', DurationUs(JSON_VALUE(Properties, '$.duration')),
    '$.downloadDuration', DurationUs(JSON_VALUE(Properties, '$.downloadDuration')),
    '$.cpuTime', DurationUs(JSON_VALUE(Properties, '$.cpuTime')),
    create_if_missing => FALSE)
FROM cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
WHERE Timestamp >= TIMESTAMP '2014-03-14' AND Timestamp < TIMESTAMP '2014-03-15';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  JSON_SET(Properties,
    '$.duration', DurationUs(JSON_VALUE(Properties, '$.duration')),
    '$.downloadDuration', DurationUs(JSON_VALUE(Properties, '$.downloadDuration')),
    '$.cpuTime', DurationUs(JSON_VALUE(Properties, '$.cpuTime')),
    create_if_missing => FALSE)
FROM cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
WHERE Timestamp >= TIMESTAMP '2014-03-15' AND Timestamp < TIMESTAMP '2014-03-16';

INSERT INTO cluster_level_source_timestamp_idx_clientrequestid_noop_json_intdur.logs
  (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT
  Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
  JSON_SET(Properties,
    '$.duration', DurationUs(JSON_VALUE(Properties, '$.duration')),
    '$.downloadDuration', DurationUs(JSON_VALUE(Properties, '$.downloadDuration')),
    '$.cpuTime', DurationUs(JSON_VALUE(Properties, '$.cpuTime')),
    create_if_missing => FALSE)
FROM cluster_level_source_timestamp_idx_clientrequestid_noop_json.logs
WHERE Timestamp >= TIMESTAMP '2014-03-16' AND Timestamp < TIMESTAMP '2014-03-17';
