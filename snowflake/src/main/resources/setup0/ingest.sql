-- GigaOm table for step 1 (Case 13): filled from the setupB table, ordered by timestamp; table definition in schema.sql

INSERT INTO gigaom.PUBLIC.LOGS_C
  (timestamp, source, node, level, component, clientrequestid, message, properties)
  SELECT
    timestamp, source, node, level, component, clientrequestid, message, properties
  FROM variant_schema_ordered_cluster_day_level_source_hour.PUBLIC.LOGS_C
  ORDER BY timestamp asc;
