-- assumes schema 22

COPY INTO SIMPLE_SCHEMA_CLUSTER_DAY.PUBLIC.LOGS_C
  (timestamp, source, node, level, component, clientrequestid, message, properties)
FROM (
  SELECT $1, $2, $3, $4, $5, $6, $7, $8
  FROM @INPUT_DATABASE.PUBLIC.RAW_STAGE/1TB/
)
FILE_FORMAT = (FORMAT_NAME = 'INPUT_DATABASE.PUBLIC.CSV_GZ_NOHEADER_FORMAT')
PATTERN = '.*\\.csv\\.gz'
ON_ERROR = ABORT_STATEMENT;