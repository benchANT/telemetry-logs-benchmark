-- Copies basic_insert_by_time.logs into order_source_level_hour_message_idx_insert_by_time.logs (ordering key: Source, Level, hour; text index on lower(Message)), one INSERT per day in chronological order.
-- Each SELECT is sorted by Timestamp, so that every table receives the same stream of rows (same procedure as
-- ingest_01.sql); ClickHouse then sorts the rows by the ordering key when writing and merging parts.

TRUNCATE TABLE order_source_level_hour_message_idx_insert_by_time.logs;

INSERT INTO order_source_level_hour_message_idx_insert_by_time.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140308
ORDER BY Timestamp;

INSERT INTO order_source_level_hour_message_idx_insert_by_time.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140309
ORDER BY Timestamp;

INSERT INTO order_source_level_hour_message_idx_insert_by_time.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140310
ORDER BY Timestamp;

INSERT INTO order_source_level_hour_message_idx_insert_by_time.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140311
ORDER BY Timestamp;

INSERT INTO order_source_level_hour_message_idx_insert_by_time.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140312
ORDER BY Timestamp;

INSERT INTO order_source_level_hour_message_idx_insert_by_time.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140313
ORDER BY Timestamp;

INSERT INTO order_source_level_hour_message_idx_insert_by_time.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140314
ORDER BY Timestamp;

INSERT INTO order_source_level_hour_message_idx_insert_by_time.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140315
ORDER BY Timestamp;

INSERT INTO order_source_level_hour_message_idx_insert_by_time.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140316
ORDER BY Timestamp;
