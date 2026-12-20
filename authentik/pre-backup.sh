#!/bin/bash

set -eo pipefail
DIRNAME=$(dirname "$(realpath "$0")")

# The dump holds password hashes and the client secrets of every SSO app.
umask 077

# Replace the previous dump only once the new one is complete.
docker exec authentik-db pg_dumpall -c -U authentik | gzip > "$DIRNAME/dump.sql.gz.tmp"
mv "$DIRNAME/dump.sql.gz.tmp" "$DIRNAME/dump.sql.gz"
