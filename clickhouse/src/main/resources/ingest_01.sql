-- Copies basic.logs into basic_insert_by_time.logs: one INSERT per day in chronological order, each sorted by Timestamp
-- (earliest first). Without an ordering key, the insert order determines the physical order of the rows.
-- The tables with an ordering key are loaded the same way from basic_insert_by_time (ingest_02.sql ...).

TRUNCATE TABLE basic_insert_by_time.logs;

INSERT INTO basic_insert_by_time.logs
SELECT * FROM basic.logs
WHERE toYYYYMMDD(Timestamp) = 20140308
ORDER BY Timestamp;

INSERT INTO basic_insert_by_time.logs
SELECT * FROM basic.logs
WHERE toYYYYMMDD(Timestamp) = 20140309
ORDER BY Timestamp;

INSERT INTO basic_insert_by_time.logs
SELECT * FROM basic.logs
WHERE toYYYYMMDD(Timestamp) = 20140310
ORDER BY Timestamp;

INSERT INTO basic_insert_by_time.logs
SELECT * FROM basic.logs
WHERE toYYYYMMDD(Timestamp) = 20140311
ORDER BY Timestamp;

INSERT INTO basic_insert_by_time.logs
SELECT * FROM basic.logs
WHERE toYYYYMMDD(Timestamp) = 20140312
ORDER BY Timestamp;

INSERT INTO basic_insert_by_time.logs
SELECT * FROM basic.logs
WHERE toYYYYMMDD(Timestamp) = 20140313
ORDER BY Timestamp;

INSERT INTO basic_insert_by_time.logs
SELECT * FROM basic.logs
WHERE toYYYYMMDD(Timestamp) = 20140314
ORDER BY Timestamp;

INSERT INTO basic_insert_by_time.logs
SELECT * FROM basic.logs
WHERE toYYYYMMDD(Timestamp) = 20140315
ORDER BY Timestamp;

INSERT INTO basic_insert_by_time.logs
SELECT * FROM basic.logs
WHERE toYYYYMMDD(Timestamp) = 20140316
ORDER BY Timestamp;
