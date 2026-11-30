-- assumes schema 23 (database production_variant)
-- Loads the stage the same way as ingest_01.sql (COPY INTO from the files, in file order); only
-- Properties is parsed into the VARIANT column.
-- PARSE_JSON, because TRY_PARSE_JSON isn't allowed in COPY transformations
-- (https://docs.snowflake.com/en/user-guide/data-load-transform). PARSE_JSON returns NULL for empty and
-- whitespace-only strings; every non-empty value of the data parses (data check of 2026-11-13). Should a
-- value fail to parse, ON_ERROR = ABORT_STATEMENT stops the load instead of storing NULL.

use role sysadmin;

-- ---------------------------------------------------------------------------------------------
-- 1) The load
-- ---------------------------------------------------------------------------------------------

COPY INTO PRODUCTION_VARIANT.PUBLIC.LOGS_C
  (timestamp, source, node, level, component, clientrequestid, message, properties)
FROM (
  SELECT $1, $2, $3, $4, $5, $6, $7, PARSE_JSON($8)
  FROM @INPUT_DATABASE.PUBLIC.RAW_STAGE/1TB/
)
FILE_FORMAT = (FORMAT_NAME = 'INPUT_DATABASE.PUBLIC.CSV_GZ_NOHEADER_FORMAT')
PATTERN = '.*\\.csv\\.gz'
ON_ERROR = ABORT_STATEMENT;

-- ---------------------------------------------------------------------------------------------
-- 2) Load checks
-- ---------------------------------------------------------------------------------------------

-- 2a) rows per day; expected: 4,091,441,279 rows in total, per day as in EVALUATION_METHODOLOGY.md,
--     Section 8 (= simple_schema)
select to_date(timestamp) as day, count(*) as n
from production_variant.public.logs_c
group by 1
order by 1;

-- 2b) shape of Properties; expected: 82,902,386 + 80,602,777 = 163,505,163 objects, 1,521,552 arrays,
--     and, if the rest is empty as presumed, 3,926,414,564 NULLs and no other values (JSON scalars)
select count_if(is_object(properties)) as objects,
       count_if(is_array(properties)) as arrays,
       count_if(properties is null) as nulls,
       count(*) - count_if(is_object(properties)) - count_if(is_array(properties))
                - count_if(properties is null) as other
from production_variant.public.logs_c;

-- 2c) keys and types; expected: identical to the data check of 2026-11-13 on simple_schema
--     (OriginalSize, compressedSize, rowCount, size INTEGER; cpuTime, downloadDuration, duration,
--     format VARCHAR; 82,902,386 or 80,602,777 per key)
select f.key, typeof(f.value) as type, count(*) as n
from production_variant.public.logs_c,
     lateral flatten(input => properties) f
where is_object(properties)
group by 1, 2
order by 1, 2;

-- 2d) layout against the plain table (both loaded from the stage in file order): number of
--     micro-partitions, overlaps and depth on the timestamp; expected: close to simple_schema
select system$clustering_information('production_variant.public.logs_c', '(timestamp)');
select system$clustering_information('simple_schema.public.logs_c', '(timestamp)');
