-- Copies basic_insert_by_time.logs into order_level_source_hour_message_idx_json_2_insert_by_time.logs (schema_16.sql),
-- one INSERT per day in chronological order, each sorted by Timestamp, as ingest_14.sql.
-- Properties is converted to a JSON object before the cast to JSON: an empty string or the JSON value null becomes {},
-- a JSON object is kept as it is, anything else (lists in single quotes) becomes {"array": <text with ' replaced by ">}.
-- A text for which the result is no valid JSON makes the INSERT fail, so no row is changed silently.

TRUNCATE TABLE order_level_source_hour_message_idx_json_2_insert_by_time.logs;

INSERT INTO order_level_source_hour_message_idx_json_2_insert_by_time.logs
SELECT
    Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
    multiIf(Properties = '', '{}',
            isValidJSON(Properties) AND JSONType(Properties) = 'Object', Properties,
            isValidJSON(Properties) AND JSONType(Properties) = 'Null', '{}', concat('{"array":', replaceAll(Properties, '\'', '"'), '}'))
FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140308
ORDER BY Timestamp;

INSERT INTO order_level_source_hour_message_idx_json_2_insert_by_time.logs
SELECT
    Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
    multiIf(Properties = '', '{}',
            isValidJSON(Properties) AND JSONType(Properties) = 'Object', Properties,
            isValidJSON(Properties) AND JSONType(Properties) = 'Null', '{}',
            concat('{"array":', replaceAll(Properties, '\'', '"'), '}'))
FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140309
ORDER BY Timestamp;

INSERT INTO order_level_source_hour_message_idx_json_2_insert_by_time.logs
SELECT
    Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
    multiIf(Properties = '', '{}',
            isValidJSON(Properties) AND JSONType(Properties) = 'Object', Properties,
            isValidJSON(Properties) AND JSONType(Properties) = 'Null', '{}',
            concat('{"array":', replaceAll(Properties, '\'', '"'), '}'))
FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140310
ORDER BY Timestamp;

INSERT INTO order_level_source_hour_message_idx_json_2_insert_by_time.logs
SELECT
    Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
    multiIf(Properties = '', '{}',
            isValidJSON(Properties) AND JSONType(Properties) = 'Object', Properties,
            isValidJSON(Properties) AND JSONType(Properties) = 'Null', '{}',
            concat('{"array":', replaceAll(Properties, '\'', '"'), '}'))
FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140311
ORDER BY Timestamp;

INSERT INTO order_level_source_hour_message_idx_json_2_insert_by_time.logs
SELECT
    Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
    multiIf(Properties = '', '{}',
            isValidJSON(Properties) AND JSONType(Properties) = 'Object', Properties,
            isValidJSON(Properties) AND JSONType(Properties) = 'Null', '{}',
            concat('{"array":', replaceAll(Properties, '\'', '"'), '}'))
FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140312
ORDER BY Timestamp;

INSERT INTO order_level_source_hour_message_idx_json_2_insert_by_time.logs
SELECT
    Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
    multiIf(Properties = '', '{}',
            isValidJSON(Properties) AND JSONType(Properties) = 'Object', Properties,
            isValidJSON(Properties) AND JSONType(Properties) = 'Null', '{}',
            concat('{"array":', replaceAll(Properties, '\'', '"'), '}'))
FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140313
ORDER BY Timestamp;

INSERT INTO order_level_source_hour_message_idx_json_2_insert_by_time.logs
SELECT
    Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
    multiIf(Properties = '', '{}',
            isValidJSON(Properties) AND JSONType(Properties) = 'Object', Properties,
            isValidJSON(Properties) AND JSONType(Properties) = 'Null', '{}',
            concat('{"array":', replaceAll(Properties, '\'', '"'), '}'))
FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140314
ORDER BY Timestamp;

INSERT INTO order_level_source_hour_message_idx_json_2_insert_by_time.logs
SELECT
    Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
    multiIf(Properties = '', '{}',
            isValidJSON(Properties) AND JSONType(Properties) = 'Object', Properties,
            isValidJSON(Properties) AND JSONType(Properties) = 'Null', '{}',
            concat('{"array":', replaceAll(Properties, '\'', '"'), '}'))
FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140315
ORDER BY Timestamp;

INSERT INTO order_level_source_hour_message_idx_json_2_insert_by_time.logs
SELECT
    Timestamp, Source, Node, Level, Component, ClientRequestId, Message,
    multiIf(Properties = '', '{}',
            isValidJSON(Properties) AND JSONType(Properties) = 'Object', Properties,
            isValidJSON(Properties) AND JSONType(Properties) = 'Null', '{}',
            concat('{"array":', replaceAll(Properties, '\'', '"'), '}'))
FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140316
ORDER BY Timestamp;
