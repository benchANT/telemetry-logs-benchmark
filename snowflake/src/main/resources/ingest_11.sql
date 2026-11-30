-- extends ingest_10.sql: converts time string fields to integer microseconds in-place
-- duration, cpuTime, downloadDuration: "[D.]HH:MM:SS.fffffff" -> INT microseconds
-- day prefix detected by checking if '.' appears before the first ':'
-- OBJECT_INSERT with update_flag=true replaces the existing key's value.
-- COALESCE falls back to the original string if conversion fails (TRY_CAST returns NULL),
-- preventing data loss from NULL replacement.
-- Note: source data has 7 fractional digits (100ns); storing microseconds rounds to nearest.
-- non-object values (arrays, primitives, NULL) pass through unchanged

INSERT INTO variant_schema_time_opt_ordered_cluster_day_level_source_hour.PUBLIC.LOGS_C
  (timestamp, source, node, level, component, clientrequestid, message, properties)
  SELECT
    timestamp, source, node, level, component, clientrequestid, message,
    CASE
      WHEN p IS NOT NULL AND TYPEOF(p) = 'OBJECT' THEN
        OBJECT_INSERT(
          OBJECT_INSERT(
            OBJECT_INSERT(p, 'downloadDuration',
              COALESCE(CASE WHEN p:downloadDuration IS NOT NULL THEN
                CASE
                  WHEN position('.', p:downloadDuration::string) > 0
                       AND position('.', p:downloadDuration::string) < position(':', p:downloadDuration::string)
                  THEN TRY_CAST(split_part(p:downloadDuration::string, '.', 1) AS INT) * 86400000000
                     + TRY_CAST(split_part(SUBSTR(p:downloadDuration::string, position('.', p:downloadDuration::string) + 1), ':', 1) AS INT) * 3600000000
                     + TRY_CAST(split_part(SUBSTR(p:downloadDuration::string, position('.', p:downloadDuration::string) + 1), ':', 2) AS INT) * 60000000
                     + ROUND(TRY_CAST(split_part(SUBSTR(p:downloadDuration::string, position('.', p:downloadDuration::string) + 1), ':', 3) AS FLOAT) * 1000000)::INT
                  ELSE TRY_CAST(split_part(p:downloadDuration::string, ':', 1) AS INT) * 3600000000
                     + TRY_CAST(split_part(p:downloadDuration::string, ':', 2) AS INT) * 60000000
                     + ROUND(TRY_CAST(split_part(p:downloadDuration::string, ':', 3) AS FLOAT) * 1000000)::INT
                END
              END, p:downloadDuration), true),
            'cpuTime',
            COALESCE(CASE WHEN p:cpuTime IS NOT NULL THEN
              CASE
                WHEN position('.', p:cpuTime::string) > 0
                     AND position('.', p:cpuTime::string) < position(':', p:cpuTime::string)
                THEN TRY_CAST(split_part(p:cpuTime::string, '.', 1) AS INT) * 86400000000
                   + TRY_CAST(split_part(SUBSTR(p:cpuTime::string, position('.', p:cpuTime::string) + 1), ':', 1) AS INT) * 3600000000
                   + TRY_CAST(split_part(SUBSTR(p:cpuTime::string, position('.', p:cpuTime::string) + 1), ':', 2) AS INT) * 60000000
                   + ROUND(TRY_CAST(split_part(SUBSTR(p:cpuTime::string, position('.', p:cpuTime::string) + 1), ':', 3) AS FLOAT) * 1000000)::INT
                ELSE TRY_CAST(split_part(p:cpuTime::string, ':', 1) AS INT) * 3600000000
                   + TRY_CAST(split_part(p:cpuTime::string, ':', 2) AS INT) * 60000000
                   + ROUND(TRY_CAST(split_part(p:cpuTime::string, ':', 3) AS FLOAT) * 1000000)::INT
              END
            END, p:cpuTime), true),
          'duration',
          COALESCE(CASE WHEN p:duration IS NOT NULL THEN
            CASE
              WHEN position('.', p:duration::string) > 0
                   AND position('.', p:duration::string) < position(':', p:duration::string)
              THEN TRY_CAST(split_part(p:duration::string, '.', 1) AS INT) * 86400000000
                 + TRY_CAST(split_part(SUBSTR(p:duration::string, position('.', p:duration::string) + 1), ':', 1) AS INT) * 3600000000
                 + TRY_CAST(split_part(SUBSTR(p:duration::string, position('.', p:duration::string) + 1), ':', 2) AS INT) * 60000000
                 + ROUND(TRY_CAST(split_part(SUBSTR(p:duration::string, position('.', p:duration::string) + 1), ':', 3) AS FLOAT) * 1000000)::INT
              ELSE TRY_CAST(split_part(p:duration::string, ':', 1) AS INT) * 3600000000
                 + TRY_CAST(split_part(p:duration::string, ':', 2) AS INT) * 60000000
                 + ROUND(TRY_CAST(split_part(p:duration::string, ':', 3) AS FLOAT) * 1000000)::INT
            END
          END, p:duration), true)
      ELSE p
    END
  FROM (
    SELECT
      timestamp, source, node, level, component, clientrequestid, message,
      TRY_PARSE_JSON(properties) AS p
    FROM SIMPLE_SCHEMA.PUBLIC.LOGS_C
  )
  ORDER BY timestamp asc;
