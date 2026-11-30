-- Loads the 1 TB data set into production_json_dataidx.logs (schema_18.sql), one INSERT per day, in the same way as
-- ingest_00.sql (same files, same CSV reading, same timestamp parsing; <data-url>: see ingest_00.sql).
-- Properties is converted to a JSON object before the cast to JSON:
--   - an empty value or the JSON value null becomes {};
--   - a JSON object keeps its keys and values, except the durations (duration, cpuTime, downloadDuration), whose
--     text [d.]hh:mm:ss[.fffffff] becomes an integer: whole microseconds, the 7th fractional digit truncated;
--     a duration that does not parse stays text;
--   - anything else (lists in single quotes) becomes {"array": <text with ' replaced by ">}.
-- After the load, part 2 of schema_18.sql adds the indexes.
-- Identical to ingest_17.sql apart from the database name.

-- 2014-03-08
INSERT INTO production_json_dataidx.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT ts, b, c, d, e, f, g,
       multiIf(h = '', '{}',
               isValidJSON(h) AND JSONType(h) = 'Object',
                 concat('{', arrayStringConcat(arrayMap(kv -> concat(toJSONString(kv.1), ':',
                             if(indexOf(dur_keys, kv.1) > 0 AND dur_us[indexOf(dur_keys, kv.1)] IS NOT NULL,
                                toString(assumeNotNull(dur_us[indexOf(dur_keys, kv.1)])),
                                kv.2)),
                           JSONExtractKeysAndValuesRaw(h)), ','), '}'),
               isValidJSON(h) AND JSONType(h) = 'Null', '{}',
               concat('{"array":', replaceAll(h, '\'', '"'), '}'))
FROM (
    SELECT parseDateTime64BestEffort(a, 7, 'UTC') AS ts, b, c, d, e, f, g, h,
           ['duration', 'cpuTime', 'downloadDuration'] AS dur_keys,
           arrayMap(G -> if(empty(G), NULL,
                            (((toInt64OrZero(G[1]) * 24 + toInt64OrZero(G[2])) * 60 + toInt64OrZero(G[3])) * 60 + toInt64OrZero(G[4])) * 1000000
                            + toInt64OrZero(substring(concat(G[5], '000000'), 1, 6))),
                    [extractGroups(JSONExtractString(h, 'duration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'cpuTime'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'downloadDuration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$')]) AS dur_us
    FROM s3('<data-url>/2014/03/08/*/*',
            NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip')
);

-- 2014-03-09
INSERT INTO production_json_dataidx.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT ts, b, c, d, e, f, g,
       multiIf(h = '', '{}',
               isValidJSON(h) AND JSONType(h) = 'Object',
                 concat('{', arrayStringConcat(arrayMap(kv -> concat(toJSONString(kv.1), ':',
                             if(indexOf(dur_keys, kv.1) > 0 AND dur_us[indexOf(dur_keys, kv.1)] IS NOT NULL,
                                toString(assumeNotNull(dur_us[indexOf(dur_keys, kv.1)])),
                                kv.2)),
                           JSONExtractKeysAndValuesRaw(h)), ','), '}'),
               isValidJSON(h) AND JSONType(h) = 'Null', '{}',
               concat('{"array":', replaceAll(h, '\'', '"'), '}'))
FROM (
    SELECT parseDateTime64BestEffort(a, 7, 'UTC') AS ts, b, c, d, e, f, g, h,
           ['duration', 'cpuTime', 'downloadDuration'] AS dur_keys,
           arrayMap(G -> if(empty(G), NULL,
                            (((toInt64OrZero(G[1]) * 24 + toInt64OrZero(G[2])) * 60 + toInt64OrZero(G[3])) * 60 + toInt64OrZero(G[4])) * 1000000
                            + toInt64OrZero(substring(concat(G[5], '000000'), 1, 6))),
                    [extractGroups(JSONExtractString(h, 'duration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'cpuTime'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'downloadDuration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$')]) AS dur_us
    FROM s3('<data-url>/2014/03/09/*/*',
            NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip')
);

-- 2014-03-10
INSERT INTO production_json_dataidx.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT ts, b, c, d, e, f, g,
       multiIf(h = '', '{}',
               isValidJSON(h) AND JSONType(h) = 'Object',
                 concat('{', arrayStringConcat(arrayMap(kv -> concat(toJSONString(kv.1), ':',
                             if(indexOf(dur_keys, kv.1) > 0 AND dur_us[indexOf(dur_keys, kv.1)] IS NOT NULL,
                                toString(assumeNotNull(dur_us[indexOf(dur_keys, kv.1)])),
                                kv.2)),
                           JSONExtractKeysAndValuesRaw(h)), ','), '}'),
               isValidJSON(h) AND JSONType(h) = 'Null', '{}',
               concat('{"array":', replaceAll(h, '\'', '"'), '}'))
FROM (
    SELECT parseDateTime64BestEffort(a, 7, 'UTC') AS ts, b, c, d, e, f, g, h,
           ['duration', 'cpuTime', 'downloadDuration'] AS dur_keys,
           arrayMap(G -> if(empty(G), NULL,
                            (((toInt64OrZero(G[1]) * 24 + toInt64OrZero(G[2])) * 60 + toInt64OrZero(G[3])) * 60 + toInt64OrZero(G[4])) * 1000000
                            + toInt64OrZero(substring(concat(G[5], '000000'), 1, 6))),
                    [extractGroups(JSONExtractString(h, 'duration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'cpuTime'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'downloadDuration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$')]) AS dur_us
    FROM s3('<data-url>/2014/03/10/*/*',
            NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip')
);

-- 2014-03-11
INSERT INTO production_json_dataidx.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT ts, b, c, d, e, f, g,
       multiIf(h = '', '{}',
               isValidJSON(h) AND JSONType(h) = 'Object',
                 concat('{', arrayStringConcat(arrayMap(kv -> concat(toJSONString(kv.1), ':',
                             if(indexOf(dur_keys, kv.1) > 0 AND dur_us[indexOf(dur_keys, kv.1)] IS NOT NULL,
                                toString(assumeNotNull(dur_us[indexOf(dur_keys, kv.1)])),
                                kv.2)),
                           JSONExtractKeysAndValuesRaw(h)), ','), '}'),
               isValidJSON(h) AND JSONType(h) = 'Null', '{}',
               concat('{"array":', replaceAll(h, '\'', '"'), '}'))
FROM (
    SELECT parseDateTime64BestEffort(a, 7, 'UTC') AS ts, b, c, d, e, f, g, h,
           ['duration', 'cpuTime', 'downloadDuration'] AS dur_keys,
           arrayMap(G -> if(empty(G), NULL,
                            (((toInt64OrZero(G[1]) * 24 + toInt64OrZero(G[2])) * 60 + toInt64OrZero(G[3])) * 60 + toInt64OrZero(G[4])) * 1000000
                            + toInt64OrZero(substring(concat(G[5], '000000'), 1, 6))),
                    [extractGroups(JSONExtractString(h, 'duration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'cpuTime'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'downloadDuration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$')]) AS dur_us
    FROM s3('<data-url>/2014/03/11/*/*',
            NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip')
);

-- 2014-03-12
INSERT INTO production_json_dataidx.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT ts, b, c, d, e, f, g,
       multiIf(h = '', '{}',
               isValidJSON(h) AND JSONType(h) = 'Object',
                 concat('{', arrayStringConcat(arrayMap(kv -> concat(toJSONString(kv.1), ':',
                             if(indexOf(dur_keys, kv.1) > 0 AND dur_us[indexOf(dur_keys, kv.1)] IS NOT NULL,
                                toString(assumeNotNull(dur_us[indexOf(dur_keys, kv.1)])),
                                kv.2)),
                           JSONExtractKeysAndValuesRaw(h)), ','), '}'),
               isValidJSON(h) AND JSONType(h) = 'Null', '{}',
               concat('{"array":', replaceAll(h, '\'', '"'), '}'))
FROM (
    SELECT parseDateTime64BestEffort(a, 7, 'UTC') AS ts, b, c, d, e, f, g, h,
           ['duration', 'cpuTime', 'downloadDuration'] AS dur_keys,
           arrayMap(G -> if(empty(G), NULL,
                            (((toInt64OrZero(G[1]) * 24 + toInt64OrZero(G[2])) * 60 + toInt64OrZero(G[3])) * 60 + toInt64OrZero(G[4])) * 1000000
                            + toInt64OrZero(substring(concat(G[5], '000000'), 1, 6))),
                    [extractGroups(JSONExtractString(h, 'duration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'cpuTime'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'downloadDuration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$')]) AS dur_us
    FROM s3('<data-url>/2014/03/12/*/*',
            NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip')
);

-- 2014-03-13
INSERT INTO production_json_dataidx.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT ts, b, c, d, e, f, g,
       multiIf(h = '', '{}',
               isValidJSON(h) AND JSONType(h) = 'Object',
                 concat('{', arrayStringConcat(arrayMap(kv -> concat(toJSONString(kv.1), ':',
                             if(indexOf(dur_keys, kv.1) > 0 AND dur_us[indexOf(dur_keys, kv.1)] IS NOT NULL,
                                toString(assumeNotNull(dur_us[indexOf(dur_keys, kv.1)])),
                                kv.2)),
                           JSONExtractKeysAndValuesRaw(h)), ','), '}'),
               isValidJSON(h) AND JSONType(h) = 'Null', '{}',
               concat('{"array":', replaceAll(h, '\'', '"'), '}'))
FROM (
    SELECT parseDateTime64BestEffort(a, 7, 'UTC') AS ts, b, c, d, e, f, g, h,
           ['duration', 'cpuTime', 'downloadDuration'] AS dur_keys,
           arrayMap(G -> if(empty(G), NULL,
                            (((toInt64OrZero(G[1]) * 24 + toInt64OrZero(G[2])) * 60 + toInt64OrZero(G[3])) * 60 + toInt64OrZero(G[4])) * 1000000
                            + toInt64OrZero(substring(concat(G[5], '000000'), 1, 6))),
                    [extractGroups(JSONExtractString(h, 'duration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'cpuTime'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'downloadDuration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$')]) AS dur_us
    FROM s3('<data-url>/2014/03/13/*/*',
            NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip')
);

-- 2014-03-14
INSERT INTO production_json_dataidx.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT ts, b, c, d, e, f, g,
       multiIf(h = '', '{}',
               isValidJSON(h) AND JSONType(h) = 'Object',
                 concat('{', arrayStringConcat(arrayMap(kv -> concat(toJSONString(kv.1), ':',
                             if(indexOf(dur_keys, kv.1) > 0 AND dur_us[indexOf(dur_keys, kv.1)] IS NOT NULL,
                                toString(assumeNotNull(dur_us[indexOf(dur_keys, kv.1)])),
                                kv.2)),
                           JSONExtractKeysAndValuesRaw(h)), ','), '}'),
               isValidJSON(h) AND JSONType(h) = 'Null', '{}',
               concat('{"array":', replaceAll(h, '\'', '"'), '}'))
FROM (
    SELECT parseDateTime64BestEffort(a, 7, 'UTC') AS ts, b, c, d, e, f, g, h,
           ['duration', 'cpuTime', 'downloadDuration'] AS dur_keys,
           arrayMap(G -> if(empty(G), NULL,
                            (((toInt64OrZero(G[1]) * 24 + toInt64OrZero(G[2])) * 60 + toInt64OrZero(G[3])) * 60 + toInt64OrZero(G[4])) * 1000000
                            + toInt64OrZero(substring(concat(G[5], '000000'), 1, 6))),
                    [extractGroups(JSONExtractString(h, 'duration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'cpuTime'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'downloadDuration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$')]) AS dur_us
    FROM s3('<data-url>/2014/03/14/*/*',
            NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip')
);

-- 2014-03-15
INSERT INTO production_json_dataidx.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT ts, b, c, d, e, f, g,
       multiIf(h = '', '{}',
               isValidJSON(h) AND JSONType(h) = 'Object',
                 concat('{', arrayStringConcat(arrayMap(kv -> concat(toJSONString(kv.1), ':',
                             if(indexOf(dur_keys, kv.1) > 0 AND dur_us[indexOf(dur_keys, kv.1)] IS NOT NULL,
                                toString(assumeNotNull(dur_us[indexOf(dur_keys, kv.1)])),
                                kv.2)),
                           JSONExtractKeysAndValuesRaw(h)), ','), '}'),
               isValidJSON(h) AND JSONType(h) = 'Null', '{}',
               concat('{"array":', replaceAll(h, '\'', '"'), '}'))
FROM (
    SELECT parseDateTime64BestEffort(a, 7, 'UTC') AS ts, b, c, d, e, f, g, h,
           ['duration', 'cpuTime', 'downloadDuration'] AS dur_keys,
           arrayMap(G -> if(empty(G), NULL,
                            (((toInt64OrZero(G[1]) * 24 + toInt64OrZero(G[2])) * 60 + toInt64OrZero(G[3])) * 60 + toInt64OrZero(G[4])) * 1000000
                            + toInt64OrZero(substring(concat(G[5], '000000'), 1, 6))),
                    [extractGroups(JSONExtractString(h, 'duration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'cpuTime'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'downloadDuration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$')]) AS dur_us
    FROM s3('<data-url>/2014/03/15/*/*',
            NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip')
);

-- 2014-03-16
INSERT INTO production_json_dataidx.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT ts, b, c, d, e, f, g,
       multiIf(h = '', '{}',
               isValidJSON(h) AND JSONType(h) = 'Object',
                 concat('{', arrayStringConcat(arrayMap(kv -> concat(toJSONString(kv.1), ':',
                             if(indexOf(dur_keys, kv.1) > 0 AND dur_us[indexOf(dur_keys, kv.1)] IS NOT NULL,
                                toString(assumeNotNull(dur_us[indexOf(dur_keys, kv.1)])),
                                kv.2)),
                           JSONExtractKeysAndValuesRaw(h)), ','), '}'),
               isValidJSON(h) AND JSONType(h) = 'Null', '{}',
               concat('{"array":', replaceAll(h, '\'', '"'), '}'))
FROM (
    SELECT parseDateTime64BestEffort(a, 7, 'UTC') AS ts, b, c, d, e, f, g, h,
           ['duration', 'cpuTime', 'downloadDuration'] AS dur_keys,
           arrayMap(G -> if(empty(G), NULL,
                            (((toInt64OrZero(G[1]) * 24 + toInt64OrZero(G[2])) * 60 + toInt64OrZero(G[3])) * 60 + toInt64OrZero(G[4])) * 1000000
                            + toInt64OrZero(substring(concat(G[5], '000000'), 1, 6))),
                    [extractGroups(JSONExtractString(h, 'duration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'cpuTime'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$'),
                     extractGroups(JSONExtractString(h, 'downloadDuration'), '^(?:(\\d+)\\.)?(\\d+):(\\d+):(\\d+)(?:\\.(\\d+))?$')]) AS dur_us
    FROM s3('<data-url>/2014/03/16/*/*',
            NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip')
);
