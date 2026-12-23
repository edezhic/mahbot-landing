#!/usr/bin/env bash
# Proves the public address serves the real page and its icons over HTTPS and nothing over plain HTTP.
# Runs on the runner. The site is HTTPS only: every HTTP request must answer with a permanent redirect.
set -euo pipefail

: "${SITE_DOMAIN:?SITE_DOMAIN is not set}" "${DEPLOY_HOST:?DEPLOY_HOST is not set}"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

source "$(dirname "${BASH_SOURCE[0]}")/http.sh"
source "$(dirname "${BASH_SOURCE[0]}")/pages.sh"

fail() { echo "::error::$*"; exit 1; }

http=(--resolve "$SITE_DOMAIN:80:$DEPLOY_HOST")
https=(--resolve "$SITE_DOMAIN:443:$DEPLOY_HOST")
www_http=(--resolve "www.$SITE_DOMAIN:80:$DEPLOY_HOST")
www_https=(--resolve "www.$SITE_DOMAIN:443:$DEPLOY_HOST")
base="https://$SITE_DOMAIN"

# A request that never answered is reported as that, never as an empty answer.
probe() { # <url> [curl args...]; sets $code and $location
  local url=$1 out
  shift
  out=$(request -o /dev/null -w '%{http_code} %{redirect_url}' "$@" "$url") || fail "$url did not answer"
  read -r code location <<<"$out"
  [ "$code" != 000 ] || fail "$url did not answer"
}

# The redirect is asserted, never followed: the path and query must survive to the encrypted apex.
expect_redirect() { # <url> <expected location> [curl args...]
  local url=$1 expected=$2
  shift 2
  probe "$url" "$@"
  [ "$code" = 301 ] || fail "$url answered '$code'; it must redirect permanently to $expected"
  [ "$location" = "$expected" ] || fail "$url redirected to '$location', not '$expected'"
}

target="https://$SITE_DOMAIN/en/?probe=1"
expect_redirect "http://$SITE_DOMAIN/en/?probe=1" "$target" "${http[@]}"

for lang in en ru es; do
  expect_landing_page "$base" "$lang" "${https[@]}"
done

# The twelve capability pages answer the same way over HTTPS: their language, their canonical address,
# one request, compressed, varied by encoding alone and confirmable.
for address in "${pages[@]}"; do
  expect_capability_page "$base" "$address" "${https[@]}"
done

# A pick on a capability page redirects to that page's slashed address without caching.
capability_pick=$(request -o /dev/null -w '%{http_code} %{redirect_url} %header{cache-control}' "${https[@]}" \
  "$base/ru/automations/?lang=ru") || fail "a pick on a capability page did not answer"
[ "$capability_pick" = "302 $base/ru/automations/ no-store" ] ||
  fail "a pick on a capability page answered '$capability_pick'"

# The icons are separate files with their own types and a day's cache, served as the vendored bytes.
expect_icons "$base" "$tmp" "${https[@]}"

# The entry answers with the page itself, not a redirect: a first-time visitor gets English.
probe "$base/" "${https[@]}"
[ "$code" = 200 ] || fail "$base/ answered '$code', not 200"
[ -z "$location" ] || fail "$base/ redirected to '$location'; the entry must answer with the page"
expect_entry_lang "$base" en 'a first-time visitor' "${https[@]}"
expect_entry_lang "$base" ru 'Accept-Language: ru' "${https[@]}" -H 'Accept-Language: ru'
expect_entry_lang "$base" ru 'a stored pick over Accept-Language: es' "${https[@]}" \
  -H 'Cookie: lang-choice=ru' -H 'Accept-Language: es'

# Compression is negotiated, and a missing Accept-Encoding means the page travels as it is.
expect_header 'a br request' content-encoding br "${https[@]}" -H 'Accept-Encoding: br' "$base/en/"
expect_header 'a gzip request' content-encoding gzip "${https[@]}" -H 'Accept-Encoding: gzip' "$base/en/"
expect_header 'a request without Accept-Encoding' content-encoding '' "${https[@]}" "$base/en/"

# The current validator is confirmed with an empty 304 that repeats everything describing the body.
expect_confirmation '/en/' "${https[@]}" -H 'Accept-Encoding: br' "$base/en/"

# The language cookie is a session preference written only by a pick: a page view must never set it,
# and over HTTPS the pick must be Secure.
expect_cookie_rules "$base" "${https[@]}"

# The entry varies by the language cookie, so a cache in front must be told.
expect_header_has 'the entry' vary Cookie "${https[@]}" "$base/"

# www lands on the encrypted apex from both schemes; the proxy issues one certificate per hostname.
expect_redirect "http://www.$SITE_DOMAIN/en/?probe=1" "$target" "${www_http[@]}"
expect_redirect "https://www.$SITE_DOMAIN/en/?probe=1" "$target" "${www_https[@]}"

# HSTS is set by the proxy on every encrypted answer, and on no plain one, without includeSubDomains or preload.
expect_header 'the encrypted apex' strict-transport-security 'max-age=15552000' "${https[@]}" "$base/"
expect_header 'the encrypted www redirect' strict-transport-security 'max-age=15552000' \
  "${www_https[@]}" "https://www.$SITE_DOMAIN/en/?probe=1"
expect_header 'plain HTTP' strict-transport-security '' "${http[@]}" "http://$SITE_DOMAIN/en/?probe=1"
expect_header 'plain HTTP on www' strict-transport-security '' \
  "${www_http[@]}" "http://www.$SITE_DOMAIN/en/?probe=1"

echo "verify: http://$SITE_DOMAIN redirects permanently to https://$SITE_DOMAIN, which serves the page itself at the entry and at /en/, /ru/, /es/ and the twelve capability pages in one request over a valid certificate, compresses and confirms it, varies a capability page by encoding alone, serves the vendored icons with their own types and a day's cache, sets HSTS, and records a language only on a pick"
