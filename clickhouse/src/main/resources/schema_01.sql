-- As schema_00 (basic): no ordering key, partitioned by day; the rows are inserted in time order (ingest_01.sql).

CREATE DATABASE basic_insert_by_time;

CREATE TABLE basic_insert_by_time.logs (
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
