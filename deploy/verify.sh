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

# A request that never answered is reported as that, never as an empty answer.
probe() { # <url> [curl args...]; sets $code and $location
  local url=$1 out
  shift
  out=$(fields "$@" "$url") || fail "$url did not answer"
  read -r code location <<<"$out"
  [ "$code" != 000 ] || fail "$url did not answer"
}

# The redirect is asserted, never followed blindly: the path and query must survive on the way to
# the encrypted apex, and plain HTTP must never serve the page.
expect_redirect() { # <url> <expected location> [curl args...]
  local url=$1 expected=$2
  shift 2
  probe "$url" "$@"
  [ "$code" = 301 ] || fail "$url answered '$code'; it must redirect permanently to $expected"
  [ "$location" = "$expected" ] || fail "$url redirected to '$location', not '$expected'"
}

target="https://$SITE_DOMAIN/en/?probe=1"
expect_redirect "http://$SITE_DOMAIN/en/?probe=1" "$target" "${http[@]}"

expect_page() { # <lang>
  local lang=$1 body
  body=$(request "${https[@]}" "$base/$lang/") || fail "$base/$lang/ did not answer with a valid certificate"
  case $body in *"<html lang=\"$lang\""*) ;; *) fail "$base/$lang/ did not carry lang=$lang" ;; esac
  case $body in *MahBot*) ;; *) fail "$base/$lang/ did not name MahBot" ;; esac
}

for lang in en ru es; do
  expect_page "$lang"
done

css=$(request -o /dev/null -w '%{http_code} %{content_type}' "${https[@]}" "$base/styles.css") ||
  fail "$base/styles.css did not answer"
case $css in "200 text/css"*) ;; *) fail "$base/styles.css answered '$css', not 200 text/css" ;; esac

# The entry sends the visitor to their language; the page, not the status, is the proof.
entry=$(request -L "${https[@]}" "$base/") || fail "$base/ did not answer"
case $entry in *'<html lang="en"'*) ;; *) fail "the entry did not reach the English page" ;; esac
case $entry in *MahBot*) ;; *) fail "the entry did not name MahBot" ;; esac

# The language cookie is a session preference written only by a pick in the switcher. A page view
# must never set it, and over HTTPS the pick must be Secure.
headers_of() { request -o /dev/null -D - "$@" | tr -d '\r'; }
set_cookie_of() { headers_of "$@" | grep -i '^set-cookie:' || true; }

for lang in en ru es; do
  [ -z "$(set_cookie_of "${https[@]}" "$base/$lang/")" ] || fail "$base/$lang/ set a cookie on a plain visit"
done
[ -z "$(set_cookie_of "${https[@]}" "$base/")" ] || fail "$base/ set a cookie on a plain visit"

# The entry answers by the cookie and by the browser's preferences, so a cache in front must be told.
entry_vary=$(request -o /dev/null -w '%header{vary}' "${https[@]}" "$base/")
case $entry_vary in *Cookie*) ;; *) fail "$base/ did not declare Vary: Cookie, got '$entry_vary'" ;; esac

pick=$(request -o /dev/null -w '%{http_code} %{redirect_url} %header{cache-control}' "${https[@]}" "$base/ru/?lang=ru")
[ "$pick" = "302 $base/ru/ no-store" ] || fail "a pick in the switcher answered '$pick'"

# The whole header is asserted: the four attributes, no expiry, and nothing else.
cookie=$(set_cookie_of "${https[@]}" "$base/ru/?lang=ru")
[ "${cookie#*: }" = "lang-choice=ru; Path=/; Secure; HttpOnly; SameSite=Lax" ] ||
  fail "a pick wrote '$cookie', not the session cookie with Path=/, Secure, HttpOnly and SameSite=Lax"

# www lands on the encrypted apex from both schemes; the proxy issues one certificate per hostname.
expect_redirect "http://www.$SITE_DOMAIN/en/?probe=1" "$target" --resolve "www.$SITE_DOMAIN:80:$DEPLOY_HOST"
expect_redirect "https://www.$SITE_DOMAIN/en/?probe=1" "$target" --resolve "www.$SITE_DOMAIN:443:$DEPLOY_HOST"

echo "verify: http://$SITE_DOMAIN redirects permanently to https://$SITE_DOMAIN, which serves the page with a valid certificate and records a language only on a pick"
