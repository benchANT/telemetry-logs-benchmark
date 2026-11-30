-- Loads the 1 TB data set into basic.logs (schema_00.sql), one INSERT per day (2014-03-08 .. 2014-03-16).
-- <data-url>: location of the data files (gzip-compressed CSV without a header row, one folder per day);
-- NOSIGN reads a public bucket without credentials.
-- Timestamps are parsed with all 7 fractional digits (DateTime64(7)).

INSERT INTO basic.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT parseDateTime64BestEffort(a, 7, 'UTC'), b, c, d, e, f, g, h
FROM s3('<data-url>/2014/03/08/*/*',
        NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip');

INSERT INTO basic.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT parseDateTime64BestEffort(a, 7, 'UTC'), b, c, d, e, f, g, h
FROM s3('<data-url>/2014/03/09/*/*',
        NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip');

INSERT INTO basic.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT parseDateTime64BestEffort(a, 7, 'UTC'), b, c, d, e, f, g, h
FROM s3('<data-url>/2014/03/10/*/*',
        NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip');

INSERT INTO basic.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT parseDateTime64BestEffort(a, 7, 'UTC'), b, c, d, e, f, g, h
FROM s3('<data-url>/2014/03/11/*/*',
        NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip');

INSERT INTO basic.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT parseDateTime64BestEffort(a, 7, 'UTC'), b, c, d, e, f, g, h
FROM s3('<data-url>/2014/03/12/*/*',
        NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip');

INSERT INTO basic.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT parseDateTime64BestEffort(a, 7, 'UTC'), b, c, d, e, f, g, h
FROM s3('<data-url>/2014/03/13/*/*',
        NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip');

INSERT INTO basic.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT parseDateTime64BestEffort(a, 7, 'UTC'), b, c, d, e, f, g, h
FROM s3('<data-url>/2014/03/14/*/*',
        NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip');

INSERT INTO basic.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT parseDateTime64BestEffort(a, 7, 'UTC'), b, c, d, e, f, g, h
FROM s3('<data-url>/2014/03/15/*/*',
        NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip');

INSERT INTO basic.logs (Timestamp, Source, Node, Level, Component, ClientRequestId, Message, Properties)
SELECT parseDateTime64BestEffort(a, 7, 'UTC'), b, c, d, e, f, g, h
FROM s3('<data-url>/2014/03/16/*/*',
        NOSIGN, 'CSV', 'a String, b String, c String, d String, e String, f String, g String, h String', 'gzip');
