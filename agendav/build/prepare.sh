#!/bin/bash

set -e

DIRNAME=$(dirname "$(realpath "$0")")

# Clones AgenDAV into ./src, ready for `docker build`. Run by
# .github/workflows/agendav-image.yml. Renovate bumps the version below.
AGENDAV_VERSION=4.0.0
SRC=$DIRNAME/src

if [ ! -d "$SRC/.git" ]; then
    git clone --depth 1 --branch "$AGENDAV_VERSION" \
        https://github.com/agendav/agendav.git "$SRC"
else
    git -C "$SRC" fetch --depth 1 --force origin \
        "refs/tags/$AGENDAV_VERSION:refs/tags/$AGENDAV_VERSION"
    git -C "$SRC" checkout --quiet --force "$AGENDAV_VERSION"
fi
