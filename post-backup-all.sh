#!/bin/bash

# Runs every deployed stack's post-backup.sh, then reports whatever failed here
# or in pre-backup-all.sh to Gotify, using backup.env (see backup.env.sample).
# Always exits 0, so a failed stack doesn't make borgmatic skip its next steps.

DIRNAME=$(dirname "$(realpath "$0")")
FAILURES=$DIRNAME/.backup-failures

for script in "$DIRNAME"/*/post-backup.sh; do
    stack=$(dirname "$script")
    if [[ -z $(sudo docker ps -aq --filter "label=com.docker.compose.project.working_dir=$stack") ]]; then
        echo "Skipping $(basename "$stack"): not deployed"
        continue
    fi
    if ! sudo "$script"; then
        echo "FAILED: $script" >&2
        echo "$(basename "$stack"): post-backup.sh failed, it may still be stopped" | sudo tee -a "$FAILURES" >/dev/null
    fi
done

[[ -s $FAILURES ]] || exit 0

echo "Backup problems:" >&2
sudo cat "$FAILURES" >&2

if [[ ! -e $DIRNAME/backup.env ]]; then
    echo "No backup.env, so nothing was sent to Gotify" >&2
    exit 0
fi
source "$DIRNAME/backup.env"

# Gotify was only just started, so give it time to answer. The token goes in
# through stdin to keep it out of the process list.
if ! curl -fsS -o /dev/null --retry 10 --retry-delay 3 --retry-all-errors \
    -H @- \
    --form-string "title=Backup problems on $(hostname)" \
    --form-string "message=$(sudo cat "$FAILURES")" \
    --form-string "priority=8" \
    "$GOTIFY_URL/message" <<< "X-Gotify-Key: $GOTIFY_TOKEN"; then
    echo "Could not notify Gotify" >&2
fi

exit 0
