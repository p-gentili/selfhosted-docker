#!/bin/bash

DIRNAME=$(dirname "$(realpath "$0")")
COMPOSE=$DIRNAME/docker-compose.yml
source $DIRNAME/.env

docker compose -f $COMPOSE down -v

DUMP="$DIRNAME/dump.sql.gz"
if [[ -e $DUMP ]]; then
    echo "Restoring Authentik DB backup..."
    docker compose -f $COMPOSE up -d --wait postgresql
    gunzip < $DUMP | docker exec -i authentik-db psql -q -U authentik -d authentik    # Restore Backup
fi

docker compose -f $COMPOSE up -d
