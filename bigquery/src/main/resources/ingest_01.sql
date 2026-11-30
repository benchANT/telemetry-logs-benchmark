-- Copies basic.logs into basic_insert_by_time.logs (schema_01.sql): one INSERT per day in chronological order, each
-- sorted by Timestamp (earliest first). Each statement reads one daily partition of basic.logs (all columns) and
-- writes one daily partition, so every partition is written by one statement. Whether BigQuery keeps the order of an
-- INSERT ... SELECT ... ORDER BY in storage is not documented. The TRUNCATE makes the script repeatable; on a fresh
-- table, it changes nothing.

TRUNCATE TABLE basic_insert_by_time.logs;

INSERT INTO basic_insert_by_time.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties
FROM basic.logs
WHERE Timestamp >= TIMESTAMP '2014-03-08' AND Timestamp < TIMESTAMP '2014-03-09'
ORDER BY Timestamp ASC;

INSERT INTO basic_insert_by_time.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties
FROM basic.logs
WHERE Timestamp >= TIMESTAMP '2014-03-09' AND Timestamp < TIMESTAMP '2014-03-10'
ORDER BY Timestamp ASC;

INSERT INTO basic_insert_by_time.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties
FROM basic.logs
WHERE Timestamp >= TIMESTAMP '2014-03-10' AND Timestamp < TIMESTAMP '2014-03-11'
ORDER BY Timestamp ASC;

INSERT INTO basic_insert_by_time.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties
FROM basic.logs
WHERE Timestamp >= TIMESTAMP '2014-03-11' AND Timestamp < TIMESTAMP '2014-03-12'
ORDER BY Timestamp ASC;

INSERT INTO basic_insert_by_time.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties
FROM basic.logs
WHERE Timestamp >= TIMESTAMP '2014-03-12' AND Timestamp < TIMESTAMP '2014-03-13'
ORDER BY Timestamp ASC;

INSERT INTO basic_insert_by_time.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties
FROM basic.logs
WHERE Timestamp >= TIMESTAMP '2014-03-13' AND Timestamp < TIMESTAMP '2014-03-14'
ORDER BY Timestamp ASC;

INSERT INTO basic_insert_by_time.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties
FROM basic.logs
WHERE Timestamp >= TIMESTAMP '2014-03-14' AND Timestamp < TIMESTAMP '2014-03-15'
ORDER BY Timestamp ASC;

INSERT INTO basic_insert_by_time.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties
FROM basic.logs
WHERE Timestamp >= TIMESTAMP '2014-03-15' AND Timestamp < TIMESTAMP '2014-03-16'
ORDER BY Timestamp ASC;

INSERT INTO basic_insert_by_time.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties
FROM basic.logs
WHERE Timestamp >= TIMESTAMP '2014-03-16' AND Timestamp < TIMESTAMP '2014-03-17'
ORDER BY Timestamp ASC;
