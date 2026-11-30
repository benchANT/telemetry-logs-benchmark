-- As schema_11 (ordering key: Level, Source, hour), with a text index on lower(Message). The index is defined on the
-- expression, not with a preprocessor, so that the queries keep their semantics on tables with and without it.

CREATE DATABASE order_level_source_hour_message_idx_insert_by_time;

CREATE TABLE order_level_source_hour_message_idx_insert_by_time.logs (
    `Timestamp` DateTime64(7),
    `Source` LowCardinality(String),
    `Node` LowCardinality(String),
    `Level` LowCardinality(String),
    `Component` LowCardinality(String),
    `ClientRequestId` String,
    `Message` String,
    `Properties` String,
    INDEX idx_message_lower lower(Message) TYPE text(tokenizer = 'splitByNonAlpha')
)
PARTITION BY toYYYYMMDD(Timestamp)
ORDER BY (Level, Source, toStartOfHour(Timestamp))
