INSERT INTO variant_schema_time_opt_ordered_cluster_day_level_source_hour_retry.PUBLIC.LOGS_C
  (timestamp, source, node, level, component, clientrequestid, message, properties)
  SELECT
    timestamp, source, node, level, component, clientrequestid, message, properties
  FROM variant_schema_time_opt_ordered_cluster_day_level_source_hour.PUBLIC.LOGS_C
  ORDER BY timestamp asc;