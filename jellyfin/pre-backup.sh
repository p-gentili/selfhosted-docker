#!/bin/bash

set -e
DIRNAME=$(dirname "$(realpath "$0")")
COMPOSE=$DIRNAME/docker-compose.yml

# ./config holds live SQLite databases, which a file-level copy only captures
# consistently while the container is stopped.
docker compose -f $COMPOSE stop
