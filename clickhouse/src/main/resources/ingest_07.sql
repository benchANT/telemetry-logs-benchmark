-- Copies basic_insert_by_time.logs into order_level_source_insert_shuffled.logs (ordering key: Level, Source), one INSERT per day in chronological order.
-- As ingest_05.sql, but each SELECT is sorted by a hash of the row instead of by Timestamp: within a day, the rows
-- arrive in a pseudo-random but repeatable order, the worst case of a non-chronological load within the day
-- partitions. ClickHouse then sorts the rows by the ordering key when writing and merging parts.

TRUNCATE TABLE order_level_source_insert_shuffled.logs;

INSERT INTO order_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140308
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140309
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140310
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140311
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140312
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140313
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140314
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140315
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);

INSERT INTO order_level_source_insert_shuffled.logs
SELECT * FROM basic_insert_by_time.logs
WHERE toYYYYMMDD(Timestamp) = 20140316
ORDER BY cityHash64(ClientRequestId, Timestamp, Message);
