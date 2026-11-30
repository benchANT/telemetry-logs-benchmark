-- As schema_00 (basic), with Properties as JSON without type hints (conversion in ingest_18.sql) and six indexes:
-- minmax on Timestamp, set(0) on Source and on Level, bloom_filter(0.001) on ClientRequestId, and text indexes
-- on lower(Message) and lower(toString(Properties)). Run part 1, then ingest_18.sql, then part 2.

-- Part 1: database and table (before the load)

CREATE DATABASE production_json_dataidx;

CREATE TABLE production_json_dataidx.logs (
    `Timestamp` DateTime64(7),
    `Source` LowCardinality(String),
    `Node` LowCardinality(String),
    `Level` LowCardinality(String),
    `Component` LowCardinality(String),
    `ClientRequestId` String,
    `Message` String,
    `Properties` JSON
)
PARTITION BY toYYYYMMDD(Timestamp);

-- Part 2: indexes (after the load). ADD INDEX only defines an index; MATERIALIZE INDEX builds it on the existing
-- parts in the background. Run the MATERIALIZE INDEX statements one at a time.

ALTER TABLE production_json_dataidx.logs
    ADD INDEX idx_timestamp_minmax Timestamp TYPE minmax,
    ADD INDEX idx_source_set Source TYPE set(0),
    ADD INDEX idx_level_set Level TYPE set(0),
    ADD INDEX idx_clientrequestid_bf ClientRequestId TYPE bloom_filter(0.001),
    ADD INDEX idx_message_lower lower(Message) TYPE text(tokenizer = 'splitByNonAlpha'),
    ADD INDEX idx_properties_lower lower(toString(Properties)) TYPE text(tokenizer = 'splitByNonAlpha');

ALTER TABLE production_json_dataidx.logs MATERIALIZE INDEX idx_timestamp_minmax;
ALTER TABLE production_json_dataidx.logs MATERIALIZE INDEX idx_source_set;
ALTER TABLE production_json_dataidx.logs MATERIALIZE INDEX idx_level_set;
ALTER TABLE production_json_dataidx.logs MATERIALIZE INDEX idx_clientrequestid_bf;
ALTER TABLE production_json_dataidx.logs MATERIALIZE INDEX idx_message_lower;
ALTER TABLE production_json_dataidx.logs MATERIALIZE INDEX idx_properties_lower;
