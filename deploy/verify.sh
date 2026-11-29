#!/usr/bin/env bash
# Proves the public address serves the real page over HTTPS and nothing over plain HTTP. Runs on the
# runner. The site is HTTPS only: every HTTP request must answer with a permanent redirect.
set -euo pipefail

: "${SITE_DOMAIN:?SITE_DOMAIN is not set}" "${DEPLOY_HOST:?DEPLOY_HOST is not set}"

request() { curl --silent --show-error --max-time 30 "$@"; }
fields() { request -o /dev/null -w '%{http_code} %{redirect_url}' "$@"; }
fail() { echo "::error::$*"; exit 1; }

http=(--resolve "$SITE_DOMAIN:80:$DEPLOY_HOST")
https=(--resolve "$SITE_DOMAIN:443:$DEPLOY_HOST")
base="https://$SITE_DOMAIN"

# The redirect is asserted, never followed blindly: the path and query must survive on the way to
# the encrypted apex, and plain HTTP must never serve the page.
read -r code location <<<"$(fields "${http[@]}" "http://$SITE_DOMAIN/en/?probe=1")"
[ "$code" = 301 ] || fail "http://$SITE_DOMAIN/en/ answered '$code'; it must redirect permanently to HTTPS"
[ "$location" = "https://$SITE_DOMAIN/en/?probe=1" ] || fail "http://$SITE_DOMAIN/en/ redirected to '$location', not 'https://$SITE_DOMAIN/en/?probe=1'"

expect_page() { # <lang>
  local lang=$1 body
  body=$(request "${https[@]}" "$base/$lang/") || fail "$base/$lang/ did not answer with a valid certificate"
  case $body in *"<html lang=\"$lang\""*) ;; *) fail "$base/$lang/ did not carry lang=$lang" ;; esac
  case $body in *MahBot*) ;; *) fail "$base/$lang/ did not carry the wordmark" ;; esac
}

for lang in en ru es; do
  expect_page "$lang"
done

css=$(request -o /dev/null -w '%{http_code} %{content_type}' "${https[@]}" "$base/styles.css")
case $css in "200 text/css"*) ;; *) fail "/styles.css answered $css" ;; esac

# The entry sends the visitor to their language; the page, not the status, is the proof.
entry=$(request -L "${https[@]}" "$base/") || fail "$base/ did not answer"
case $entry in *'<html lang="en"'*) ;; *) fail "the entry did not reach the English page" ;; esac
case $entry in *MahBot*) ;; *) fail "the entry did not carry the wordmark" ;; esac

# www lands on the encrypted apex from both schemes; the proxy issues one certificate per hostname.
target="https://$SITE_DOMAIN/en/?probe=1"
read -r code location <<<"$(fields --resolve "www.$SITE_DOMAIN:80:$DEPLOY_HOST" "http://www.$SITE_DOMAIN/en/?probe=1")"
[ "$code" = 301 ] || fail "www over HTTP answered '$code'"
[ "$location" = "$target" ] || fail "www over HTTP redirected to '$location', not '$target'"

read -r code location <<<"$(fields --resolve "www.$SITE_DOMAIN:443:$DEPLOY_HOST" "https://www.$SITE_DOMAIN/en/?probe=1")"
[ "$code" = 301 ] || fail "www over HTTPS answered '$code'"
[ "$location" = "$target" ] || fail "www over HTTPS redirected to '$location', not '$target'"

echo "verify: http://$SITE_DOMAIN redirects permanently to https://$SITE_DOMAIN, which serves the page with a valid certificate"
