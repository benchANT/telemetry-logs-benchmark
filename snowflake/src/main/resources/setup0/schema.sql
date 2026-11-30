-- GigaOm table for step 1 (reproduce GigaOm, Case 13): table definition from bootstrap.sql in this folder
-- (Properties VARIANT, CLUSTER BY (Timestamp, Level, Source, Node, Component)), database gigaom;
-- no search optimization

create database gigaom;

create or replace TABLE gigaom.public.logs_c  
cluster by (Timestamp, Level, Source, Node, Component)( 
    TIMESTAMP TIMESTAMP_NTZ(9), 
    SOURCE VARCHAR(16777216), 
    NODE VARCHAR(16777216), 
    LEVEL VARCHAR(16777216), 
    COMPONENT VARCHAR(16777216), 
    CLIENTREQUESTID VARCHAR(16777216), 
    MESSAGE VARCHAR(16777216), 
    PROPERTIES VARIANT 
);
