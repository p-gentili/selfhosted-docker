#!/bin/bash

set -e

DIRNAME=$(dirname "$(realpath "$0")")

# Clones AgenDAV into ./src and repairs its production Dockerfile, ready for
# `docker build`. Run by .github/workflows/agendav-image.yml. Renovate bumps the
# version below.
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

# Upstream's production Dockerfile runs `chmod -R 750 /app/var`, but var/ holds
# only generated files and its .gitkeep was deleted in ae1c3504 ("fix(docker):
# Ensure write access to var dir") without updating that Dockerfile — so the
# directory is missing from a clean checkout and the build fails there. Their
# CI never builds this Dockerfile, so it shipped broken in 3.3.0. Recreating
# the directory is the entire fix, and keeps upstream's Dockerfile usable
# unmodified.
mkdir -p "$SRC/var"

# Second bug in the same Dockerfile: package.json defines the asset build as
# four steps (build:assets = templates + copy + css + js), but the Dockerfile
# runs only three, skipping build:copy. That step is what copies the icon
# fonts out of node_modules — Font Awesome and Bootstrap glyphicons — plus the
# fullcalendar locales and jquery-ui theme images. All of them are gitignored,
# so they exist nowhere else, and the compiled CSS then requests
# ../../font/fa/fontawesome-webfont.woff2 and friends, which 404: every
# calendar icon renders broken.
#
# Insert the missing step rather than vendoring their Dockerfile. The guard
# makes an upstream change to this line a loud failure instead of silently
# returning broken icons; the grep makes it a no-op once upstream fixes it.
if ! grep -q 'npm run build:copy' "$SRC/Dockerfile"; then
    if ! grep -q '&& npm run build:css \\' "$SRC/Dockerfile"; then
        echo "$SRC/Dockerfile: expected '&& npm run build:css \\' not found." >&2
        echo "Upstream changed the asset build; re-check it before bumping." >&2
        exit 1
    fi
    sed -i 's|&& npm run build:css \\|\&\& npm run build:copy \\\n    \&\& npm run build:css \\|' \
        "$SRC/Dockerfile"
fi
