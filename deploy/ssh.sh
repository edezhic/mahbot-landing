#!/usr/bin/env bash
# SSH to the deploy host with the key and host key pinned by the workflow.
set -euo pipefail

exec ssh \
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
  "$@"
