-- Copies basic_insert_by_time.logs into order_hour_level_source_insert_shuffled.logs (ordering key: hour, Level, Source), one INSERT per day in chronological order.
-- As ingest_07.sql: each SELECT is sorted by a hash of the row instead of by Timestamp, so within a day the rows
-- arrive in the same pseudo-random but repeatable order as for order_level_source_insert_shuffled.

TRUNCATE TABLE order_hour_level_source_insert_shuffled.logs;

INSERT INTO order_hour_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140308
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_hour_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140309
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_hour_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140310
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_hour_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140311
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_hour_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140312
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_hour_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140313
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_hour_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140314
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_hour_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140315
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_hour_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140316
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);
