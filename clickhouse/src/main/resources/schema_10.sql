-- As schema_00 (basic), with the ordering key: hour, Level, Source; the rows of each day are inserted in a pseudo-random order (ingest_10.sql).

CREATE DATABASE order_hour_level_source_insert_shuffled;

CREATE TABLE order_hour_level_source_insert_shuffled.logs (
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
ORDER BY (toStartOfHour(Timestamp), Level, Source)
