-- As schema_00 (basic), with Properties as JSON without type hints (conversion in ingest_17.sql) and a text index
-- on each of the seven text columns. Run part 1, then ingest_17.sql, then part 2.

-- Part 1: database and table (before the load)

CREATE DATABASE production_json_idx;

CREATE TABLE production_json_idx.logs (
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

ALTER TABLE production_json_idx.logs ADD INDEX idx_source Source TYPE text(tokenizer = 'splitByNonAlpha');
ALTER TABLE production_json_idx.logs ADD INDEX idx_node Node TYPE text(tokenizer = 'splitByNonAlpha');
ALTER TABLE production_json_idx.logs ADD INDEX idx_level Level TYPE text(tokenizer = 'splitByNonAlpha');
ALTER TABLE production_json_idx.logs ADD INDEX idx_component Component TYPE text(tokenizer = 'splitByNonAlpha');
ALTER TABLE production_json_idx.logs ADD INDEX idx_clientrequestid ClientRequestId TYPE text(tokenizer = 'splitByNonAlpha');
ALTER TABLE production_json_idx.logs ADD INDEX idx_message_lower lower(Message) TYPE text(tokenizer = 'splitByNonAlpha');
ALTER TABLE production_json_idx.logs ADD INDEX idx_properties_lower lower(toString(Properties)) TYPE text(tokenizer = 'splitByNonAlpha');

ALTER TABLE production_json_idx.logs MATERIALIZE INDEX idx_source;
ALTER TABLE production_json_idx.logs MATERIALIZE INDEX idx_node;
ALTER TABLE production_json_idx.logs MATERIALIZE INDEX idx_level;
ALTER TABLE production_json_idx.logs MATERIALIZE INDEX idx_component;
ALTER TABLE production_json_idx.logs MATERIALIZE INDEX idx_clientrequestid;
ALTER TABLE production_json_idx.logs MATERIALIZE INDEX idx_message_lower;
ALTER TABLE production_json_idx.logs MATERIALIZE INDEX idx_properties_lower;
