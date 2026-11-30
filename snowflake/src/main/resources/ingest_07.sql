-- technically same schema as schema_01.sql, but with a different name to avoid confusion

INSERT INTO simple_schema_ordered_cluster_day_source_hour_level.PUBLIC.LOGS_C
  (timestamp, source, node, level, component, clientrequestid, message, properties)
  SELECT timestamp, source, node, level, component, clientrequestid, message, properties
  FROM SIMPLE_SCHEMA.PUBLIC.LOGS_C
  ORDER BY timestamp asc;