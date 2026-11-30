-- As schema_00 (basic), with the ordering key: Level, Source; the rows of each day are inserted in a pseudo-random order (ingest_07.sql).

CREATE DATABASE order_level_source_insert_shuffled;

CREATE TABLE order_level_source_insert_shuffled.logs (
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
ORDER BY (Level, Source)
