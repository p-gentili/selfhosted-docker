#!/bin/bash

set -eo pipefail
DIRNAME=$(dirname "$(realpath "$0")")
source $DIRNAME/.env

# Replace the previous dump only once the new one is complete.
docker exec freshrss-db pg_dumpall -c -U $DB_USER | gzip > "$DIRNAME/dump.sql.gz.tmp"
mv "$DIRNAME/dump.sql.gz.tmp" "$DIRNAME/dump.sql.gz"
