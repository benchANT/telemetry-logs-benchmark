-- As schema_00 (basic), with the ordering key: Level, Source, hour.

CREATE DATABASE order_level_source_hour_insert_by_time;

CREATE TABLE order_level_source_hour_insert_by_time.logs (
    `Timestamp` DateTime64(7),
    `Source` LowCardinality(String),
    `Node` LowCardinality(String),
    `Level` LowCardinality(String),
    `Component` LowCardinality(String),
    `ClientRequestId` String,
    `Message` String,
    `Properties` String
)
PARTITION BY toYYYYMMDD(Timestamp)
ORDER BY (Level, Source, toStartOfHour(Timestamp))
