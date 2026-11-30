-- loads the query-unaware table (schema_23.sql) from the stage the same way as ingest_01.sql (COPY INTO
-- from the files, in file order); only Properties is parsed into the VARIANT column.
-- PARSE_JSON, because TRY_PARSE_JSON isn't allowed in COPY transformations (Snowflake documentation,
-- "Transforming data during a load"). PARSE_JSON returns NULL for empty and whitespace-only strings;
-- every non-empty value of the data parses. Should a value fail to parse, ON_ERROR = ABORT_STATEMENT
-- stops the load instead of storing NULL.

use role sysadmin;

COPY INTO PRODUCTION_VARIANT.PUBLIC.LOGS_C
  (timestamp, source, node, level, component, clientrequestid, message, properties)
FROM (
  SELECT $1, $2, $3, $4, $5, $6, $7, PARSE_JSON($8)
  FROM @INPUT_DATABASE.PUBLIC.RAW_STAGE/1TB/
)
FILE_FORMAT = (FORMAT_NAME = 'INPUT_DATABASE.PUBLIC.CSV_GZ_NOHEADER_FORMAT')
PATTERN = '.*\\.csv\\.gz'
ON_ERROR = ABORT_STATEMENT;
