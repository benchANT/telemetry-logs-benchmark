-- same as ingest_06.sql but targets the VARIANT schema (schema_10.sql)
-- TRY_PARSE_JSON converts the varchar JSON string to VARIANT; empty strings and NULLs become NULL
-- (JSON objects, arrays, and primitives are stored as-is; rowCount/compressedSize are
--  already JSON numbers in the source data, so no field conversion is needed)

INSERT INTO variant_schema_ordered_cluster_day_level_source_hour.PUBLIC.LOGS_C
  (timestamp, source, node, level, component, clientrequestid, message, properties)
  SELECT
    timestamp, source, node, level, component, clientrequestid, message,
    TRY_PARSE_JSON(properties)
  FROM SIMPLE_SCHEMA.PUBLIC.LOGS_C
  ORDER BY timestamp asc;