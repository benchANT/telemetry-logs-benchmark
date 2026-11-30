-- GigaOm's table definition (reference), written as DDL from their load command in setup.Github/bootstrap.sql
-- (bq load ... --time_partitioning_field Timestamp --time_partitioning_type HOUR
--  --clustering_fields ClientRequestId,Source,Level,Component) and their load schema setup.Github/logs.json.
-- Without the helper column PropertiesStruct of their table logs_c (setup.Github/logs-struct.json).

create or replace TABLE <tablename> (
    Timestamp TIMESTAMP,
    Source STRING,
    Node STRING,
    Level STRING,
    Component STRING,
    ClientRequestId STRING,
    Message STRING,
    Properties STRING
)
PARTITION BY TIMESTAMP_TRUNC(Timestamp, HOUR)
CLUSTER BY ClientRequestId, Source, Level, Component;
