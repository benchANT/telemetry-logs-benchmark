-- fills the table of schema_06.sql from the base table (schema_01.sql) in time order

INSERT INTO simple_schema_ordered_cluster_day_level_hour_source.PUBLIC.LOGS_C
  (timestamp, source, node, level, component, clientrequestid, message, properties)
  SELECT timestamp, source, node, level, component, clientrequestid, message, properties
  FROM SIMPLE_SCHEMA.PUBLIC.LOGS_C
  ORDER BY timestamp asc;