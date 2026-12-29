#!/bin/bash
# Loads the 1 TB data set into the database automatic_shredding (table of schema_04.kql).
# Hours with fewer than 30 million rows are combined with the following hours of the same day,
# with at most 50 million rows per .ingest command: the 205 hours of the data set give 133 commands.
# <cluster-url>: URL of the Edelbyte cluster
# <data-url>: location of the data files

PY=.venv/Scripts/python.exe   # or: .venv/bin/python

$PY edelbyte-benchmark-kit/ingest/ingest.py \
    --cluster <cluster-url> \
    --database automatic_shredding --create-database \
    --schema ../../edelbyte/src/main/resources/schema_04.kql \
    --source <data-url> \
    --auth device-code \
    --state-dir ../../edelbyte/src/main/resources/ingest-state \
    --rows-per-hour ../../edelbyte/src/main/resources/rows_per_hour_1TB.csv \
    --small-hour-rows 30000000 \
    --max-batch-rows 50000000 \
    --concurrency 8
