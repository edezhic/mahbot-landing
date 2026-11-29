#!/usr/bin/env bash
# Proves the public address serves the real page. Runs on the runner, not on the host.
set -euo pipefail

: "${SITE_DOMAIN:?SITE_DOMAIN is not set}" "${DEPLOY_HOST:?DEPLOY_HOST is not set}"

err=$(mktemp)
trap 'rm -f "$err"' EXIT

request() { curl --silent --show-error --max-time 30 "$@"; }
fields() { request -o /dev/null -w '%{http_code} %{redirect_url}' "$@"; }
fail() { echo "::error::$*"; exit 1; }

expect_page() { # <url> <lang> <curl args...>
  local url=$1 lang=$2 body
  shift 2
  body=$(request "$@" "$url") || fail "$url did not answer"
  case $body in *"<html lang=\"$lang\""*) ;; *) fail "$url did not carry lang=$lang" ;; esac
  case $body in *MahBot*) ;; *) fail "$url did not carry the wordmark" ;; esac
}

http=(--resolve "$SITE_DOMAIN:80:$DEPLOY_HOST")

# The entry redirects to a language page; the page, not the status, is the proof.
entry=$(request -L "${http[@]}" "http://$SITE_DOMAIN/") || fail "http://$SITE_DOMAIN/ did not answer"
case $entry in *'<html lang="en"'*) ;; *) fail "the entry did not reach the English page" ;; esac
case $entry in *MahBot*) ;; *) fail "the entry did not carry the wordmark" ;; esac

for lang in en ru es; do
  expect_page "http://$SITE_DOMAIN/$lang/" "$lang" "${http[@]}"
done

css=$(request -o /dev/null -w '%{http_code} %{content_type}' "${http[@]}" "http://$SITE_DOMAIN/styles.css")
case $css in "200 text/css"*) ;; *) fail "/styles.css answered $css" ;; esac

# www redirects to the apex over the same scheme, so HTTP never points at a certificate that may not exist.
read -r code url <<<"$(fields --resolve "www.$SITE_DOMAIN:80:$DEPLOY_HOST" "http://www.$SITE_DOMAIN/en/?probe=1")"
case $code in 301 | 302 | 307 | 308) ;; *) fail "www over HTTP answered $code" ;; esac
[ "$url" = "http://$SITE_DOMAIN/en/?probe=1" ] || fail "www over HTTP redirected to $url"

# TLS is expected on the first deploy, but issuance may still be running: retry, then fall back to HTTP.
tls=http
reason=""
for _ in $(seq 1 12); do
  if body=$(request --resolve "$SITE_DOMAIN:443:$DEPLOY_HOST" "https://$SITE_DOMAIN/en/" 2>"$err"); then
    case $body in *MahBot*) ;; *) fail "https://$SITE_DOMAIN/en/ did not carry the site" ;; esac
    tls=https
    break
  fi
  sleep 5
done
[ "$tls" = https ] || reason=$(tr '\n' ' ' < "$err")

if [ "$tls" = https ]; then
  entry=$(request -L --resolve "$SITE_DOMAIN:443:$DEPLOY_HOST" "https://$SITE_DOMAIN/") ||
    fail "https://$SITE_DOMAIN/ did not answer"
  case $entry in *'<html lang="en"'*) ;; *) fail "the HTTPS entry did not reach the English page" ;; esac
  read -r code url <<<"$(fields --resolve "www.$SITE_DOMAIN:443:$DEPLOY_HOST" "https://www.$SITE_DOMAIN/en/")"
  [ "$url" = "https://$SITE_DOMAIN/en/" ] || fail "www over HTTPS answered $code $url"
fi

if [ -n "${GITHUB_OUTPUT:-}" ]; then
  {
    echo "mode=$tls"
    echo "reason=$reason"
  } >> "$GITHUB_OUTPUT"
fi

if [ "$tls" = https ]; then
  echo "verify: https://$SITE_DOMAIN serves the page with a valid certificate"
else
  echo "verify: http://$SITE_DOMAIN serves the page; the certificate is not available yet: $reason"
fi
