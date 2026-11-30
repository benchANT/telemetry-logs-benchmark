-- As schema_14, with Properties as JSON without type hints and a second text index on lower(toString(Properties)).
-- Values that are not JSON objects are converted when loading (ingest_15.sql).

CREATE DATABASE order_level_source_hour_message_idx_json_insert_by_time;

CREATE TABLE order_level_source_hour_message_idx_json_insert_by_time.logs (
    `Timestamp` DateTime64(7),
    `Source` LowCardinality(String),
    `Node` LowCardinality(String),
    `Level` LowCardinality(String),
    `Component` LowCardinality(String),
    `ClientRequestId` String,
    `Message` String,
    `Properties` JSON,
    INDEX idx_message_lower lower(Message) TYPE text(tokenizer = 'splitByNonAlpha'),
    INDEX idx_properties_lower lower(toString(Properties)) TYPE text(tokenizer = 'splitByNonAlpha')
)
PARTITION BY toYYYYMMDD(Timestamp)
ORDER BY (Level, Source, toStartOfHour(Timestamp))
