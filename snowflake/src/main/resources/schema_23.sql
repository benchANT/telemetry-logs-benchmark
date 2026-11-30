-- Production evaluation (EVALUATION_METHODOLOGY.md, Section 10), indexed out-of-the-box setup, part (b):
-- the plain table of schema_01.sql (no clustering key), but with Properties as VARIANT, parsed at load.
-- The durations stay text: Snowflake's COPY can't convert them (lab report, section
-- "2026-11-13: Production: `Properties` as JSON", "Revision: the durations stay text").
-- Loaded from the stage in file order with ingest_23.sql.
-- This table gets no index; the search index is added on a zero-copy clone (schema_24.sql), so that
-- further index variants can be cloned from the same table without reloading.
-- Run as SYSADMIN, the role of the benchmark client.
-- Note: if the database exists from the first attempt of 2026-11-13 (UDF version, nothing loaded),
-- drop it first (drop database production_variant;).

use role sysadmin;

create database production_variant;

create or replace table production_variant.public.logs_c
     (
      timestamp timestamp,
      source varchar,
      node varchar,
      level varchar,
      component varchar,
      clientrequestid varchar,
      message varchar,
      properties variant
     );
