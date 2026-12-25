#!/bin/bash

# Starts an AgenDAV image the way docker-compose.yml does, with throwaway
# settings, and checks the login page, stylesheets and calendar app.
# Usage: smoke-test.sh IMAGE

set -eo pipefail

IMAGE=$1
DIRNAME=$(dirname "$(realpath "$0")")
WORK=$(mktemp -d)
NAME=agendav-smoke-$$
trap 'docker rm -fv $NAME >/dev/null 2>&1; rm -rf "$WORK"' EXIT

export AGENDAV_SITE_TITLE=test AGENDAV_TIMEZONE=UTC OPENCLOUD_FQDN=https://example.com \
    AGENDAV_CSRF_SECRET=test-only AGENDAV_SESSION_KEY=test-only
envsubst < "$DIRNAME/../settings.template.php" > "$WORK/settings.php"
chmod 755 "$WORK"
chmod 644 "$WORK/settings.php"

COMMAND=$(docker compose -f "$DIRNAME/../docker-compose.yml" config --format json |
    python3 -c 'import json, sys; print(json.load(sys.stdin)["services"]["agendav"]["command"][2])')

docker run -d --name $NAME -p 127.0.0.1::80 --tmpfs /app/database:uid=33,gid=33 \
    -v "$WORK/settings.php:/app/config/settings.php:ro" \
    -e AGENDAV_RUN_MIGRATIONS=0 "$IMAGE" sh -c "${COMMAND//\$\$/\$}" >/dev/null
URL=http://$(docker port $NAME 80/tcp | head -1)

if ! curl -fsS --retry 30 --retry-delay 1 --retry-all-errors -o "$WORK/login" "$URL/login" 2>/dev/null; then
    echo "The login page did not load." >&2
    docker logs $NAME >&2
    exit 1
fi
grep -q 'name="password"' "$WORK/login" || { echo "No password field on the login page." >&2; exit 1; }

for css in $(grep -oE '/[^" ]+\.css' "$WORK/login" | sort -u); do
    curl -fsS -o /dev/null "$URL$css"
    echo "ok $css"
done
for asset in main.js main.css; do
    curl -fsS -o /dev/null "$URL/assets/dist/app/$asset"
    echo "ok $asset"
done
docker exec $NAME sh -c 'php -v | head -1; apache2 -v | head -1'
