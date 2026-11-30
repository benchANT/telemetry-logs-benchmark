CREATE DATABASE IF NOT EXISTS input_database;

CREATE OR REPLACE FILE FORMAT input_database.public.csv_gz_format
  TYPE = CSV COMPRESSION = GZIP SKIP_HEADER = 1 FIELD_OPTIONALLY_ENCLOSED_BY = '"';

CREATE STAGE IF NOT EXISTS input_database.public.raw_stage
  FILE_FORMAT = input_database.public.csv_gz_format;

COPY FILES INTO @INPUT_DATABASE.PUBLIC.RAW_STAGE/1TB/ FROM @INPUT_DATABASE.PUBLIC.TELEMETRY_S3_STAGE DETAILED_OUTPUT = TRUE


CREATE FILE FORMAT IF NOT EXISTS INPUT_DATABASE.PUBLIC.CSV_GZ_NOHEADER_FORMAT
    TYPE = CSV
    COMPRESSION = GZIP
    FIELD_DELIMITER = ','
    RECORD_DELIMITER = '\n'
    SKIP_HEADER = 0                      -- files have no header
    FIELD_OPTIONALLY_ENCLOSED_BY = '"'   -- strings wrapped in "
    MULTI_LINE = TRUE                    -- allow line breaks inside quoted strings
    ESCAPE_UNENCLOSED_FIELD = '\\'
    NULL_IF = ('\\N')
    EMPTY_FIELD_AS_NULL = TRUE
    ERROR_ON_COLUMN_COUNT_MISMATCH = TRUE;

-- properties is the last column, so it's the one holding the JSON. If you want to query its fields directly, make it VARIANT and load it with TRY_PARSE_JSON($8) in COPY INTO. If you keep it as varchar, you can still parse it later with PARSE_JSON(properties).