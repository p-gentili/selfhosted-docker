#!/bin/bash

set -eo pipefail
DIRNAME=$(dirname "$(realpath "$0")")

# Replace the previous dump only once the new one is complete.
docker exec paperlessngx-db pg_dumpall -c -U paperless | gzip > "$DIRNAME/dump.sql.gz.tmp"
mv "$DIRNAME/dump.sql.gz.tmp" "$DIRNAME/dump.sql.gz"
