#!/bin/bash

# Runs every deployed stack's pre-backup.sh. A failing script doesn't stop the
# others, and this always exits 0: borgmatic skips the backup when its "before"
# hook fails, and could leave the stopped containers down. Failures are saved
# for post-backup-all.sh to report, because Gotify is stopped at this point.

DIRNAME=$(dirname "$(realpath "$0")")
FAILURES=$DIRNAME/.backup-failures

sudo rm -f "$FAILURES"
for script in "$DIRNAME"/*/pre-backup.sh; do
    stack=$(dirname "$script")
    if [[ -z $(sudo docker ps -aq --filter "label=com.docker.compose.project.working_dir=$stack") ]]; then
        echo "Skipping $(basename "$stack"): not deployed"
        continue
    fi
    if ! sudo "$script"; then
        echo "FAILED: $script" >&2
        echo "$(basename "$stack"): pre-backup.sh failed" | sudo tee -a "$FAILURES" >/dev/null
    fi
done

exit 0
