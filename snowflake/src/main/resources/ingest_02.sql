-- assumes schema 01
-- loads data in a perfect time order

INSERT INTO SIMPLE_SCHEMA_ORDERED.PUBLIC.LOGS_C
  (timestamp, source, node, level, component, clientrequestid, message, properties)
  SELECT timestamp, source, node, level, component, clientrequestid, message, properties
  FROM SIMPLE_SCHEMA.PUBLIC.LOGS_C
  ORDER BY timestamp asc;