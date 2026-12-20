#!/bin/bash

set -e

DIRNAME=$(dirname "$(realpath "$0")")
COMPOSE=$DIRNAME/docker-compose.yml
source $DIRNAME/.env

# Both secrets are per-installation and must never keep the sample value:
# csrf.secret protects the login form, and session.encryption.key is what
# encrypts the OpenCloud app token held in every session.
for var in AGENDAV_CSRF_SECRET AGENDAV_SESSION_KEY; do
    if [ -z "${!var}" ] || [ "${!var}" = "changeme" ]; then
        echo "$var is unset or still the sample value in .env." >&2
        echo "Generate one with: openssl rand -hex 32" >&2
        exit 1
    fi
done

mkdir -p "$DIRNAME/data" "$DIRNAME/var"

# Render the config. settings.php is generated rather than tracked because it
# carries both secrets; changes belong in settings.template.php. The explicit
# variable list keeps envsubst from touching anything else in the file.
export AGENDAV_SITE_TITLE AGENDAV_TIMEZONE OPENCLOUD_FQDN \
    AGENDAV_CSRF_SECRET AGENDAV_SESSION_KEY
envsubst '${AGENDAV_SITE_TITLE} ${AGENDAV_TIMEZONE} ${OPENCLOUD_FQDN} ${AGENDAV_CSRF_SECRET} ${AGENDAV_SESSION_KEY}' \
    < "$DIRNAME/settings.template.php" > "$DIRNAME/settings.php"
chmod 640 "$DIRNAME/settings.php"

# Apache runs its workers as www-data (uid/gid 33) inside the container, while
# bind mounts arrive owned by the host user. Only chown when it is actually
# wrong, so the common case never prompts for sudo.
for path in "$DIRNAME/data" "$DIRNAME/var" "$DIRNAME/settings.php"; do
    # Test the contents, not just the top-level directory: an earlier release
    # ran the migrations as root, which left a root-owned agendav.sqlite
    # inside an already-correct data/. Checking only the directory would skip
    # it, and Apache's workers would still be unable to write the database.
    if [ -n "$(find "$path" \( ! -user 33 -o ! -group 33 \) -print -quit 2>/dev/null)" ]; then
        sudo chown -R 33:33 "$path"
    fi
done

# The container applies database migrations itself each time it starts.
docker compose -f $COMPOSE pull
docker compose -f $COMPOSE down
docker compose -f $COMPOSE up -d
