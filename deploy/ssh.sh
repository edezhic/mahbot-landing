#!/usr/bin/env bash
# SSH to the deploy host with the key and host key pinned by the workflow. A host key that no longer
# matches is reported as what it is: the secret is stale.
set -euo pipefail

err=$(mktemp)
trap 'rm -f "$err"' EXIT

status=0
# Streamed as it arrives, so a slow command shows its progress instead of going silent; the file keeps
# the whole message for the host-key check, and `wait` lets tee finish before it is read.
ssh \
  -i "${RUNNER_TEMP:?RUNNER_TEMP is not set}/deploy_key" \
  -o IdentitiesOnly=yes \
  -o BatchMode=yes \
  -o StrictHostKeyChecking=yes \
  -o UserKnownHostsFile="${RUNNER_TEMP}/known_hosts" \
  -o GlobalKnownHostsFile=/dev/null \
  -o ConnectTimeout=15 \
  -o ServerAliveInterval=15 \
  -o ServerAliveCountMax=4 \
  "${DEPLOY_USER:?DEPLOY_USER is not set}@${DEPLOY_HOST:?DEPLOY_HOST is not set}" \
  "$@" 2> >(tee "$err" >&2) || status=$?
wait || true

if [ "$status" -ne 0 ] && grep -qE 'Host key verification failed|REMOTE HOST IDENTIFICATION HAS CHANGED' "$err"; then
  echo "::error::${DEPLOY_HOST} presented a host key that does not match the DEPLOY_HOST_KEY secret. If the droplet was rebuilt, check the new key out of band and update the secret with the line printed by: ssh-keyscan -t ed25519 ${DEPLOY_HOST}" >&2
fi
exit "$status"
