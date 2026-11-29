#!/usr/bin/env bash
# Decides whether this run deploys, skips, or fails on an incomplete configuration.
set -euo pipefail

missing=()
credentials=(DEPLOY_HOST DEPLOY_USER DEPLOY_SSH_KEY DEPLOY_HOST_KEY)
for name in "${credentials[@]}"; do
  [ -n "${!name:-}" ] || missing+=("$name")
done

output() {
  if [ -n "${GITHUB_OUTPUT:-}" ]; then printf '%s\n' "$1" >> "$GITHUB_OUTPUT"; fi
}

fail() {
  output "mode=invalid"
  output "reason=$1"
  echo "::error::$1"
  exit 1
}

if [ "${#missing[@]}" -eq "${#credentials[@]}" ]; then
  output "mode=skip"
  echo "No deployment credentials are set: build and smoke only."
  exit 0
fi

if [ "${#missing[@]}" -gt 0 ]; then
  message="The deployment credentials are incomplete: missing ${missing[*]}."
  for name in "${missing[@]}"; do
    if [ "$name" = DEPLOY_HOST_KEY ]; then
      message+=" Store the single known_hosts line printed by 'ssh-keyscan -t ed25519 <host>'. If the droplet was rebuilt, its key changed: check the new key out of band and update the secret."
    fi
  done
  fail "$message"
fi

[ -n "${SITE_DOMAIN:-}" ] || fail \
  "SITE_DOMAIN is required for a deploy: set the repository variable SITE_DOMAIN to the apex name, for example mahbot.com."

if ! [[ "$SITE_DOMAIN" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$ ]]; then
  fail "SITE_DOMAIN '$SITE_DOMAIN' is not a bare DNS name: use the apex name without www, for example mahbot.com."
fi

case "$SITE_DOMAIN" in
  www.*) fail "SITE_DOMAIN must be the apex name, without www." ;;
esac

if ! [[ "${GITHUB_SHA:-}" =~ ^[0-9a-f]{40}$ ]]; then
  fail "GITHUB_SHA is not a full commit hash."
fi

output "mode=deploy"
echo "Deploying $GITHUB_SHA to $DEPLOY_HOST for $SITE_DOMAIN."
