#!/usr/bin/env bash
# Proves the public address serves the real page and its icons over HTTPS and nothing over plain HTTP.
# Runs on the runner. The site is HTTPS only: every HTTP request must answer with a permanent redirect.
set -euo pipefail

: "${SITE_DOMAIN:?SITE_DOMAIN is not set}" "${DEPLOY_HOST:?DEPLOY_HOST is not set}"

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

source "$(dirname "${BASH_SOURCE[0]}")/http.sh"
source "$(dirname "${BASH_SOURCE[0]}")/pages.sh"

fail() { echo "::error::$*"; exit 1; }
fields() { request -o /dev/null -w '%{http_code} %{redirect_url}' "$@"; }

http=(--resolve "$SITE_DOMAIN:80:$DEPLOY_HOST")
https=(--resolve "$SITE_DOMAIN:443:$DEPLOY_HOST")
www_http=(--resolve "www.$SITE_DOMAIN:80:$DEPLOY_HOST")
www_https=(--resolve "www.$SITE_DOMAIN:443:$DEPLOY_HOST")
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
  body=$(request --fail "${https[@]}" "$base/$lang/") || fail "$base/$lang/ did not answer with a valid certificate"
  case $body in *"<html lang=\"$lang\""*) ;; *) fail "$base/$lang/ did not carry lang=$lang" ;; esac
  case $body in *MahBot*) ;; *) fail "$base/$lang/ did not name MahBot" ;; esac
  expect_self_contained "$base/$lang/" "$body" "/$lang/"
  expect_icons_declared "$base/$lang/" "$body"
  expect_how_section "$base/$lang/" "$body" "$lang"
}

for lang in en ru es; do
  expect_page "$lang"
done

# The twelve capability pages answer the same way over HTTPS: their own language, their own canonical
# address, one request, compressed, varied by encoding alone and confirmable.
for address in "${pages[@]}"; do
  expect_capability_page "$base" "$address" "${https[@]}"
done

# A pick on a capability page stays on that page and records the choice.
capability_pick=$(request -o /dev/null -w '%{http_code} %{redirect_url} %header{cache-control}' "${https[@]}" \
  "$base/ru/automations/?lang=ru") || fail "a pick on a capability page did not answer"
[ "$capability_pick" = "302 $base/ru/automations/ no-store" ] ||
  fail "a pick on a capability page answered '$capability_pick'"

css=$(request -o /dev/null -w '%{http_code} %{content_type}' "${https[@]}" "$base/styles.css") ||
  fail "$base/styles.css did not answer"
case $css in "200 text/css"*) ;; *) fail "$base/styles.css answered '$css', not 200 text/css" ;; esac

# The icons are separate files with their own types and a day's cache, and production serves the
# vendored bytes: the tab icon and the Apple touch icon are the artwork the repository carries.
expect_icon '/favicon.ico' "$base/favicon.ico" image/vnd.microsoft.icon "${https[@]}"
expect_icon '/favicon-32.png' "$base/favicon-32.png" image/png "${https[@]}"
expect_icon '/apple-touch-icon.png' "$base/apple-touch-icon.png" image/png "${https[@]}"

expect_icon_file '/favicon.ico' "$base/favicon.ico" "$tmp/favicon.ico" \
  "$root/assets/mb-icon.ico" "${https[@]}"
expect_icon_file '/favicon-32.png' "$base/favicon-32.png" "$tmp/favicon-32.png" \
  "$root/assets/favicon-32.png" "${https[@]}"
expect_png 'the tab icon' "$tmp/favicon-32.png" 32x32 6
expect_icon_file '/apple-touch-icon.png' "$base/apple-touch-icon.png" "$tmp/apple-touch-icon.png" \
  "$root/assets/apple-touch-icon.png" "${https[@]}"
expect_png 'the Apple touch icon' "$tmp/apple-touch-icon.png" 180x180 2

# The entry answers with the page itself, not a redirect: a first-time visitor gets English.
probe "$base/" "${https[@]}"
[ "$code" = 200 ] || fail "$base/ answered '$code', not 200"
[ -z "$location" ] || fail "$base/ redirected to '$location'; the entry must answer with the page"
entry=$(request --fail "${https[@]}" "$base/") || fail "$base/ did not answer"
case $entry in *'<html lang="en"'*) ;; *) fail "the entry did not serve the English page" ;; esac
case $entry in *MahBot*) ;; *) fail "the entry did not name MahBot" ;; esac
expect_how_section 'the entry' "$entry" en

# The language is asserted on the served page, never by following a redirect.
accept_ru=$(request --fail "${https[@]}" -H 'Accept-Language: ru' "$base/") ||
  fail "$base/ did not answer for Accept-Language: ru"
case $accept_ru in *'<html lang="ru"'*) ;; *) fail "Accept-Language: ru did not serve the Russian page" ;; esac

stored_ru=$(request --fail "${https[@]}" -H 'Cookie: lang-choice=ru' -H 'Accept-Language: es' "$base/") ||
  fail "$base/ did not answer for a stored pick"
case $stored_ru in *'<html lang="ru"'*) ;; *) fail "a stored ru pick lost to Accept-Language: es" ;; esac

# The page itself is one request: the styles and the copy script travel inside it, and the canonical
# names its language address.
expect_self_contained 'the page' "$entry"
expect_icons_declared 'the entry' "$entry"
case $entry in *'<footer'*) fail "the page still has a footer" ;; esac
case $entry in *'MIT OR Apache-2.0'*) fail "the page still mentions the licence" ;; esac

# The page names the newest release once the site has managed to check GitHub. What GitHub answers is
# not the runner's to control, so a version that is missing is not a failure; one that is there must
# link the release, and say what it is to a screen reader.
case $entry in
  *'class="release'*)
    case $entry in
      *'href="https://github.com/edezhic/mahbot/releases/tag/'*) ;;
      *) fail "the page's version does not link a release on GitHub" ;;
    esac
    case $entry in
      *'aria-label="MahBot '*[0-9]*) ;;
      *) fail "the page's version does not say what it is to a screen reader" ;;
    esac
    ;;
esac

# Compression is negotiated, and a missing Accept-Encoding means the page travels as it is.
expect_header 'a br request' content-encoding br "${https[@]}" -H 'Accept-Encoding: br' "$base/en/"
expect_header 'a gzip request' content-encoding gzip "${https[@]}" -H 'Accept-Encoding: gzip' "$base/en/"
expect_header 'a request without Accept-Encoding' content-encoding '' "${https[@]}" "$base/en/"

# The current validator is confirmed with an empty 304 that repeats everything describing the body.
expect_confirmation '/en/' "${https[@]}" -H 'Accept-Encoding: br' "$base/en/"

# The language cookie is a session preference written only by a pick in the switcher. A page view
# must never set it, and over HTTPS the pick must be Secure. A request that does not answer fails
# the run, so an absent header is never mistaken for silence.
for lang in en ru es; do
  cookies=$(set_cookie_of "${https[@]}" "$base/$lang/") || fail "$base/$lang/ did not answer"
  [ -z "$cookies" ] || fail "$base/$lang/ set a cookie on a plain visit"
done
cookies=$(set_cookie_of "${https[@]}" "$base/") || fail "$base/ did not answer"
[ -z "$cookies" ] || fail "$base/ set a cookie on a plain visit"

# The entry answers by the cookie and by the browser's preferences, so a cache in front must be told.
expect_header_has 'the entry' vary Cookie "${https[@]}" "$base/"

pick=$(request -o /dev/null -w '%{http_code} %{redirect_url} %header{cache-control}' "${https[@]}" "$base/ru/?lang=ru") ||
  fail "a pick in the switcher did not answer"
[ "$pick" = "302 $base/ru/ no-store" ] || fail "a pick in the switcher answered '$pick'"

# The whole header is asserted: the four attributes, no expiry, and nothing else.
cookie=$(set_cookie_of "${https[@]}" "$base/ru/?lang=ru") || fail "a pick in the switcher did not answer"
[ "${cookie#*: }" = "lang-choice=ru; Path=/; Secure; HttpOnly; SameSite=Lax" ] ||
  fail "a pick wrote '$cookie', not the session cookie with Path=/, Secure, HttpOnly and SameSite=Lax"

# www lands on the encrypted apex from both schemes; the proxy issues one certificate per hostname.
expect_redirect "http://www.$SITE_DOMAIN/en/?probe=1" "$target" "${www_http[@]}"
expect_redirect "https://www.$SITE_DOMAIN/en/?probe=1" "$target" "${www_https[@]}"

# HSTS is set by the proxy on every encrypted answer, and on no plain one. The whole value is
# asserted: no includeSubDomains, no preload.
expect_header 'the encrypted apex' strict-transport-security 'max-age=15552000' "${https[@]}" "$base/"
expect_header 'the encrypted www redirect' strict-transport-security 'max-age=15552000' \
  "${www_https[@]}" "https://www.$SITE_DOMAIN/en/?probe=1"
expect_header 'plain HTTP' strict-transport-security '' "${http[@]}" "http://$SITE_DOMAIN/en/?probe=1"
expect_header 'plain HTTP on www' strict-transport-security '' \
  "${www_http[@]}" "http://www.$SITE_DOMAIN/en/?probe=1"

echo "verify: http://$SITE_DOMAIN redirects permanently to https://$SITE_DOMAIN, which serves the page itself at the entry and at /en/, /ru/, /es/ and the twelve capability pages in one request over a valid certificate, asserts the how section's exact heading and both paragraphs between the install block and What it is, compresses and confirms it, varies a capability page by encoding alone, serves the vendored icons with their own types and a day's cache, sets HSTS, and records a language only on a pick"
