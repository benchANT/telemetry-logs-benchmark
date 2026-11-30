-- As schema_00 (basic), with the ordering key: Source, Level, hour.

CREATE DATABASE order_source_level_hour_insert_by_time;

CREATE TABLE order_source_level_hour_insert_by_time.logs (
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
ORDER BY (Source, Level, toStartOfHour(Timestamp))
