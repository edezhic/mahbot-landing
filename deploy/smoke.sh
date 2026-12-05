#!/usr/bin/env bash
# Starts the compiled artifact on a port the operating system picks and checks the entry, the pages,
# the icons, compression, validators, the one response that writes a cookie and the release version
# the page names.
# Usage: smoke.sh <binary>
set -euo pipefail

binary=$(cd "$(dirname "${1:?usage: smoke.sh <binary>}")" && pwd)/$(basename "$1")
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
pid=""
stub_pid=""

cleanup() {
  for process in "$pid" "$stub_pid"; do
    if [ -n "$process" ]; then
      kill "$process" 2>/dev/null || true
      wait "$process" 2>/dev/null || true
    fi
  done
  rm -rf "$work"
}
trap cleanup EXIT

# The verdict is one line on stdout, so the workflow can report it whether the check passed or
# failed; diagnostics go to stderr with the step log.
fail() { echo "$*"; exit 1; }

# A page carries a string, byte for byte.
has() { grep -Fq -- "$2" <<<"$1"; }

source "$(dirname "${BASH_SOURCE[0]}")/http.sh"
source "$(dirname "${BASH_SOURCE[0]}")/pages.sh"

# A .env in the working directory must not override the environment: the artifact is compiled with
# --no-compile-autoload-dotenv, and its startup line names the host and port it actually bound.
printf 'PORT=8796\nHOST=0.0.0.0\n' > "$work/.env"

# The release check is driven against a stub, so what the page names, when a new release reaches it
# and what a failed check does are deterministic and offline. The stub answers with the status and the
# body its two files hold, read afresh on every request.
mkdir "$work/stub"
printf '200\n' > "$work/stub/status"
printf '{"tag_name":"v9.9.9","html_url":"https://github.com/edezhic/mahbot/releases/tag/v9.9.9"}\n' \
  > "$work/stub/body"
(
  cd "$work/stub"
  exec bun -e '
    const server = Bun.serve({
      port: 0,
      hostname: "127.0.0.1",
      async fetch() {
        const status = Number((await Bun.file("status").text()).trim());
        return new Response(await Bun.file("body").text(), {
          status,
          headers: { "content-type": "application/json" },
        });
      },
    });
    console.log(server.port);
  '
) >"$work/stub.log" 2>&1 &
stub_pid=$!

stub_port=""
for _ in $(seq 1 40); do
  stub_port=$(grep -m1 -E '^[0-9]+$' "$work/stub.log" || true)
  [ -n "$stub_port" ] && break
  sleep 0.25
done
[ -n "$stub_port" ] || {
  cat "$work/stub.log" >&2
  fail "the release stub did not start"
}

# PORT=0 asks the operating system for a free port, so a stale server holding the default one cannot
# make the checks measure the wrong process.
( cd "$work" && exec env -u HOST PORT=0 RELEASE_API="http://127.0.0.1:$stub_port/releases/latest" \
  RELEASE_INTERVAL_MS=200 "$binary" ) >"$work/server.log" 2>&1 &
pid=$!

for _ in $(seq 1 40); do
  grep -q 'MahBot landing on ' "$work/server.log" 2>/dev/null && break
  sleep 0.25
done
startup=$(grep -m1 'MahBot landing on ' "$work/server.log" || true)
[ -n "$startup" ] || {
  cat "$work/server.log" >&2
  fail "the artifact did not start"
}
# The startup line is printed once the socket is listening, and it names the host and port actually
# bound: a .env in the working directory would have made it 0.0.0.0. The operating system chose the
# port, so the line is the only place it can be read.
if [[ $startup =~ ^MahBot\ landing\ on\ http://127\.0\.0\.1:([0-9]+)/$ ]]; then
  port=${BASH_REMATCH[1]}
else
  cat "$work/server.log" >&2
  fail "the artifact announced '$startup', not 127.0.0.1:<port>: a .env in the working directory was read"
fi

base="http://127.0.0.1:$port"

# The two desktop user agents are named once: the install-command checks depend on them.
mac='Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15'
windows='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36'

# The version the page names in one language, read from the link's accessible name.
release_version() { # <lang>
  request --fail "$base/$1/" | sed -n 's/.*aria-label="MahBot \([^ ]*\) .*/\1/p' | head -n 1
}

# The first check runs soon after the site starts serving. Waiting for it here means every validator
# below is measured on settled pages, and its arrival cannot land between two requests of a check.
for _ in $(seq 1 80); do
  [ "$(release_version en)" = "v9.9.9" ] && break
  sleep 0.25
done
[ "$(release_version en)" = "v9.9.9" ] || fail "the page never named the stub's release"

# The entry serves the page itself, not a redirect: a first-time visitor gets English.
entry=$(request -o "$work/entry.html" -w '%{http_code}' "$base/") || fail "$base/ did not answer"
[ "$entry" = "200" ] || fail "/ answered '$entry', not 200"
location=$(header_of location "$base/") || fail "/ did not answer"
[ -z "$location" ] || fail "/ sent Location '$location'; the entry must answer with the page"
body=$(<"$work/entry.html")
entry_body=$body
case $body in *'<html lang="en"'*) ;; *) fail "the entry did not serve the English page" ;; esac

# The entry picks the language by precedence: the stored pick, then the browser's preferences,
# then English. The page itself is the proof; no redirect is followed.
expect_entry_lang() { # <lang> [curl args...]
  local lang=$1 page
  shift
  page=$(request --fail "$@" "$base/") || fail "the entry did not answer for $*"
  case $page in
    *"<html lang=\"$lang\""*) ;;
    *) fail "the entry did not serve $lang for $*" ;;
  esac
}

expect_entry_lang ru -H 'Accept-Language: ru-RU,ru;q=0.9'
expect_entry_lang ru -H 'Cookie: lang-choice=ru'
expect_entry_lang ru -H 'Cookie: lang-choice=ru' -H 'Accept-Language: es'
expect_entry_lang es -H 'Cookie: lang=ru' -H 'Accept-Language: es'
expect_entry_lang en -H 'Accept-Language:'

# The page itself is one request: the styles and the copy script travel inside it, and the canonical
# names its language address.
expect_self_contained 'the entry page' "$body"

# The icons are declared once per page and are separate files, so the page's own request is unchanged.
expect_icons_declared 'the entry page' "$body"

# The page names the newest release on every page in every language: the tag as GitHub names it,
# linked to that release, marked as a token a translator must leave alone, and given an accessible
# name that says what the version is — the text alone would be thin for a screen reader.
release_label() { # <lang> <version>
  case $1 in
    en) printf 'aria-label="MahBot %s — latest release on GitHub"' "$2" ;;
    ru) printf 'aria-label="MahBot %s — последний релиз на GitHub"' "$2" ;;
    es) printf 'aria-label="MahBot %s — última versión en GitHub"' "$2" ;;
  esac
}

repository_label() { # <lang>
  case $1 in
    en) printf 'Repository' ;;
    ru) printf 'Репозиторий' ;;
    es) printf 'Repositorio' ;;
  esac
}

expect_release() { # <label> <body> <lang> <version>
  local label=$1 body=$2 lang=$3 version=$4
  has "$body" '<a class="release notranslate" translate="no"' ||
    fail "$label does not mark its version as a token to leave untranslated"
  has "$body" "href=\"https://github.com/edezhic/mahbot/releases/tag/$version\"" ||
    fail "$label does not link its version to that release"
  has "$body" "$(release_label "$lang" "$version")" ||
    fail "$label does not say what its version is to a screen reader"
  has "$body" ">$version</a>" || fail "$label does not show the version as its visible text"
}

# The marks are the page's first links, in the top-left corner before the heading; the version is the
# site's only link about releases, and no page has a footer or mentions the licence any more.
expect_marks() { # <label> <body> <lang>
  local label=$1 body=$2 lang=$3 before
  before=${body%%<h1*}
  has "$before" '<header class="site-marks">' || fail "$label does not open with the marks"
  has "$before" "aria-label=\"$(repository_label "$lang")\"" ||
    fail "$label does not name its repository mark"
  if has "$body" '<footer'; then fail "$label still has a footer"; fi
  if has "$body" 'MIT OR Apache-2.0'; then fail "$label still mentions the licence"; fi
}

# On a capability page the link back to the overview is the last thing on the page.
expect_back_last() { # <label> <body> <lang>
  local last=${2%%</main>*}
  last=${last##*<a }
  case $last in "href=\"/$3/\">"*) ;; *) fail "$1 does not end with the link back to the overview" ;; esac
}

for address in en ru es "${pages[@]}"; do
  body=$(request --fail "$base/$address/") || fail "/$address/ did not answer"
  lang=${address%%/*}
  expect_release "/$address/" "$body" "$lang" v9.9.9
  expect_marks "/$address/" "$body" "$lang"
  case $address in
    */*) expect_back_last "/$address/" "$body" "$lang" ;;
    *) expect_how_section "/$address/" "$body" "$lang" ;;
  esac
  if has "$body" 'href="https://github.com/edezhic/mahbot/releases"'; then
    fail "/$address/ still links the list of releases"
  fi
done

# The entry serves the same marks and the same how section as the language page it chose.
expect_marks 'the entry' "$entry_body" en
expect_how_section 'the entry' "$entry_body" en

# The marks are the same in every install variant, which is the one part of a landing page that
# follows the visitor's browser.
for agent in "$mac" "$windows"; do
  body=$(request --fail -A "$agent" "$base/en/") || fail "/en/ did not answer for a desktop"
  expect_release "/en/ for a desktop" "$body" en v9.9.9
  expect_marks "/en/ for a desktop" "$body" en
done

# Compression is negotiated, and a refused coding is never chosen.
expect_header 'a br request' content-encoding br -H 'Accept-Encoding: br' "$base/en/"
expect_header 'a gzip request' content-encoding gzip -H 'Accept-Encoding: gzip' "$base/en/"
expect_header 'a request offering br and gzip' content-encoding br \
  -H 'Accept-Encoding: gzip, deflate, br' "$base/en/"
expect_header 'a zstd request' content-encoding '' -H 'Accept-Encoding: zstd' "$base/en/"
expect_header 'a request without Accept-Encoding' content-encoding '' "$base/en/"
expect_header 'a request refusing br' content-encoding gzip -H 'Accept-Encoding: br;q=0, gzip' "$base/en/"
expect_header 'a request with whitespace before the weight' content-encoding br \
  -H 'Accept-Encoding: br ;q=1' "$base/en/"

# Every page travels in the coding the client asked for: Brotli when it is offered, gzip when it is not.
for lang in en ru es; do
  expect_header "/$lang/ with br" content-encoding br -H 'Accept-Encoding: br' "$base/$lang/"
  expect_header "/$lang/ with gzip" content-encoding gzip -H 'Accept-Encoding: gzip' "$base/$lang/"
done

# The validator names the exact variant: the entry and the language address share it, while a
# different coding, language or install variant gets its own.
etag_br=$(header_of etag -H 'Accept-Encoding: br' "$base/en/") || fail "/en/ did not answer"
[ -n "$etag_br" ] || fail "/en/ sent no ETag"
etag_entry=$(header_of etag -H 'Accept-Encoding: br' "$base/") || fail "/ did not answer"
[ "$etag_entry" = "$etag_br" ] || fail "the entry and /en/ sent different validators for the same page"
etag_gzip=$(header_of etag -H 'Accept-Encoding: gzip' "$base/en/") || fail "/en/ did not answer"
[ "$etag_br" != "$etag_gzip" ] || fail "br and gzip share one validator"
etag_identity=$(header_of etag "$base/en/") || fail "/en/ did not answer"
[ "$etag_identity" != "$etag_br" ] || fail "identity and br share one validator"
[ "$etag_identity" != "$etag_gzip" ] || fail "identity and gzip share one validator"
etag_ru=$(header_of etag -H 'Accept-Encoding: br' "$base/ru/") || fail "/ru/ did not answer"
[ "$etag_br" != "$etag_ru" ] || fail "en and ru share one validator"
etag_windows=$(header_of etag -H 'Accept-Encoding: br' -A "$windows" "$base/en/") ||
  fail "/en/ did not answer for a Windows desktop"
etag_none=$(header_of etag -H 'Accept-Encoding: br' -H 'User-Agent:' "$base/en/") ||
  fail "/en/ did not answer without a user agent"
[ "$etag_windows" != "$etag_none" ] || fail "the Windows and unknown install variants share one validator"

# The current validator is confirmed with an empty 304 that repeats everything describing the body.
expect_confirmation '/en/' -H 'Accept-Encoding: br' "$base/en/"
stale=$(request --fail -o /dev/null -w '%{http_code}' -H 'Accept-Encoding: br' \
  -H 'If-None-Match: "en-both-br-stale"' "$base/en/") || fail "/en/ did not answer"
[ "$stale" = "200" ] || fail "a stale validator answered $stale, not 200"
weak=$(request --fail -o /dev/null -w '%{http_code}' -H 'Accept-Encoding: br' \
  -H "If-None-Match: W/$etag_br" "$base/en/") || fail "/en/ did not answer"
[ "$weak" = "304" ] || fail "a weakened validator answered $weak, not 304"

# A new release reaches a reloading visitor: every page is rebuilt around it, so a copy a visitor
# holds is no longer confirmed. The validators of all fifteen pages are held before the change.
addresses=(en ru es "${pages[@]}")
held=()
for address in "${addresses[@]}"; do
  etag=$(header_of etag -H 'Accept-Encoding: br' "$base/$address/") || fail "/$address/ did not answer"
  held+=("$etag")
done
printf '{"tag_name":"v9.9.10","html_url":"https://github.com/edezhic/mahbot/releases/tag/v9.9.10"}\n' \
  > "$work/stub/body"
for _ in $(seq 1 80); do
  [ "$(release_version en)" = "v9.9.10" ] && break
  sleep 0.25
done
[ "$(release_version en)" = "v9.9.10" ] || fail "a new release never reached the page"
for index in "${!addresses[@]}"; do
  address=${addresses[$index]}
  status=$(request --fail -o /dev/null -w '%{http_code}' -H 'Accept-Encoding: br' \
    -H "If-None-Match: ${held[$index]}" "$base/$address/") || fail "/$address/ did not answer"
  [ "$status" = "200" ] ||
    fail "/$address/ answered $status to the validator it held before the release changed"
done
for address in ru es en/media es/automations; do
  body=$(request --fail "$base/$address/") || fail "/$address/ did not answer"
  expect_release "/$address/" "$body" "${address%%/*}" v9.9.10
done
expect_confirmation '/en/' -H 'Accept-Encoding: br' "$base/en/"

# A failed check keeps the version it last saw, says so in the log, and never stops the site: the
# version is not blanked and the pages are not rebuilt.
printf '500\n' > "$work/stub/status"
sleep 1
[ "$(release_version en)" = "v9.9.10" ] || fail "a failed check blanked the version"
status=$(request --fail -o /dev/null -w '%{http_code}' "$base/en/") || fail "/en/ did not answer"
[ "$status" = "200" ] || fail "/en/ answered $status after a failed check"
for _ in $(seq 1 40); do
  grep -q 'release check failed' "$work/server.log" && break
  sleep 0.25
done
grep -q 'release check failed' "$work/server.log" ||
  fail "a failed check left no line in the service log"

# A language address is briefly fresh; the entry, whose language depends on the visitor, is
# confirmed on every visit. Both declare every input that shapes the response.
expect_header '/en/' cache-control 'private, max-age=60, must-revalidate' "$base/en/"
expect_header_has '/en/' vary Accept-Encoding "$base/en/"
expect_header_has '/en/' vary User-Agent "$base/en/"
expect_header '/' cache-control 'private, no-cache' "$base/"
for header in Accept-Encoding User-Agent Accept-Language Cookie; do
  expect_header_has '/' vary "$header" "$base/"
done

# The language cookie is a session preference written only by a pick in the switcher: a page view
# must never set it, and a stored pick must not override an address the visitor asked for. A
# request that does not answer fails the run, so an absent header is never mistaken for silence.
for lang in en ru es; do
  cookies=$(set_cookie_of "$base/$lang/") || fail "/$lang/ did not answer"
  [ -z "$cookies" ] || fail "/$lang/ set a cookie on a plain visit"
done
cookies=$(set_cookie_of "$base/") || fail "/ did not answer"
[ -z "$cookies" ] || fail "/ set a cookie on a plain visit"

picked=$(request --fail -o /dev/null -w '%{http_code} %{redirect_url} %header{cache-control}' "$base/ru/?lang=ru") ||
  fail "a pick did not answer"
[ "$picked" = "302 $base/ru/ no-store" ] || fail "a pick answered '$picked'"

cookie=$(set_cookie_of "$base/ru/?lang=ru") || fail "a pick did not answer"
[ "${cookie#*: }" = "lang-choice=ru; Path=/; Secure; HttpOnly; SameSite=Lax" ] ||
  fail "a pick wrote '$cookie', not the session cookie with Path=/, Secure, HttpOnly and SameSite=Lax"

# An explicit address wins over a stored pick, and a marker naming another language moves nobody.
body=$(request --fail -H 'Cookie: lang-choice=es' "$base/ru/?lang=es") ||
  fail "/ru/ with a stored es pick did not answer"
case $body in *'<html lang="ru"'*) ;; *) fail "a stored pick or a mismatched marker left /ru/" ;; esac
cookies=$(set_cookie_of -H 'Cookie: lang-choice=es' "$base/ru/?lang=es") ||
  fail "a mismatched marker did not answer"
[ -z "$cookies" ] || fail "a mismatched marker wrote a cookie"

landed=$(request --fail --location "$base/ru/?lang=ru") || fail "a pick did not land on a page"
case $landed in *'<html lang="ru"'*) ;; *) fail "a pick did not land on the Russian page" ;; esac

for lang in en ru es; do
  body=$(request --fail "$base/$lang/") || fail "/$lang/ did not answer"
  case $body in *"<html lang=\"$lang\""*) ;; *) fail "/$lang/ did not carry lang=$lang" ;; esac
  case $body in *MahBot*) ;; *) fail "/$lang/ did not name MahBot" ;; esac
  expect_self_contained "/$lang/" "$body" "/$lang/"
  expect_icons_declared "/$lang/" "$body"
done

# The install block follows the user agent: one command for a desktop, both when the system is not
# confidently a desktop. A wrong guess hides the command the visitor needs, so every case is checked.
page_for() { # <user agent; empty means none>
  if [ -n "$1" ]; then request --fail -A "$1" "$base/en/"; else request --fail -H 'User-Agent:' "$base/en/"; fi
}

expect_one() { # <label> <user agent> <present> <absent>
  local body
  body=$(page_for "$2") || fail "/en/ with $1 user agent did not answer"
  has "$body" "$3" || fail "/en/ with $1 user agent is missing $3"
  if has "$body" "$4"; then fail "/en/ with $1 user agent also carries $4"; fi
}

expect_both() { # <label> <user agent>
  local body
  body=$(page_for "$2") || fail "/en/ with $1 user agent did not answer"
  has "$body" 'install.sh' || fail "/en/ with $1 user agent is missing the shell command"
  has "$body" 'install.ps1' || fail "/en/ with $1 user agent is missing the PowerShell command"
}

expect_one Windows "$windows" 'install.ps1' 'install.sh'
expect_one 'desktop macOS' "$mac" 'install.sh' 'install.ps1'
expect_one 'desktop Linux' 'Mozilla/5.0 (X11; Ubuntu; Linux x86_64; rv:126.0) Gecko/20100101 Firefox/126.0' 'install.sh' 'install.ps1'
expect_both Android 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Mobile Safari/537.36'
expect_both iOS 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1'
expect_both iPad 'Mozilla/5.0 (iPad; CPU OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1'
expect_both Googlebot 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Mobile Safari/537.36 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)'
expect_both 'an unknown' 'Mozilla/5.0 (X11; FreeBSD amd64)'
expect_both 'a missing' ''

css=$(request -o /dev/null -w '%{http_code} %{content_type}' "$base/styles.css") ||
  fail "/styles.css did not answer"
case $css in "200 text/css"*) ;; *) fail "/styles.css answered $css" ;; esac

# The icons are separate files: the tab PNG and the Apple touch icon answer with their own types and a
# day's cache, the multi-size ICO stays at the browser's default address, and the bytes are the vendored
# artwork rather than a re-encoding.
expect_icon '/favicon.ico' "$base/favicon.ico" image/vnd.microsoft.icon
expect_icon '/favicon-32.png' "$base/favicon-32.png" image/png
expect_icon '/apple-touch-icon.png' "$base/apple-touch-icon.png" image/png

expect_icon_file '/favicon.ico' "$base/favicon.ico" "$work/favicon.ico" "$root/assets/mb-icon.ico"
expect_icon_file '/favicon-32.png' "$base/favicon-32.png" "$work/favicon-32.png" "$root/assets/favicon-32.png"
expect_png 'the tab icon' "$work/favicon-32.png" 32x32 6
expect_icon_file '/apple-touch-icon.png' "$base/apple-touch-icon.png" "$work/apple-touch-icon.png" \
  "$root/assets/apple-touch-icon.png"
expect_png 'the Apple touch icon' "$work/apple-touch-icon.png" 180x180 2

# Every capability page answers, carries its language and its own canonical address, travels
# compressed, and makes none of the landing page's dependence on the visitor.
for address in "${pages[@]}"; do
  expect_capability_page "$base" "$address"
done

# A capability page is compressed like any other, and a pick there stays on that page: the marker
# names the picked language and the address names the page, so the redirect lands on the same page.
expect_header 'a capability page with gzip' content-encoding gzip -H 'Accept-Encoding: gzip' \
  "$base/en/automations/"
expect_header 'a capability page without Accept-Encoding' content-encoding '' "$base/en/automations/"

picked=$(request --fail -o /dev/null -w '%{http_code} %{redirect_url} %header{cache-control}' \
  "$base/en/automations/?lang=en") || fail "a pick on a capability page did not answer"
[ "$picked" = "302 $base/en/automations/ no-store" ] || fail "a pick on a capability page answered '$picked'"

cookie=$(set_cookie_of "$base/es/media/?lang=es") || fail "a pick on a capability page did not answer"
[ "${cookie#*: }" = "lang-choice=es; Path=/; Secure; HttpOnly; SameSite=Lax" ] ||
  fail "a pick on a capability page wrote '$cookie', not the session cookie"

landed=$(request --fail --location "$base/es/software/?lang=es") || fail "a pick did not land on a page"
case $landed in
  *'<html lang="es"'*) ;;
  *) fail "a pick on the software page did not land on its Spanish version" ;;
esac
case $landed in
  *'<link rel="canonical" href="/es/software/">'*) ;;
  *) fail "a pick on the software page landed on another page" ;;
esac

# A marker naming another language moves nobody, and a page view on a capability page sets no cookie.
body=$(request --fail -H 'Cookie: lang-choice=es' "$base/en/media/?lang=es") ||
  fail "/en/media/ with a mismatched marker did not answer"
case $body in *'<html lang="en"'*) ;; *) fail "a mismatched marker left /en/media/" ;; esac
cookies=$(set_cookie_of "$base/en/media/?lang=es") || fail "a mismatched marker did not answer"
[ -z "$cookies" ] || fail "a mismatched marker on a capability page wrote a cookie"
cookies=$(set_cookie_of "$base/ru/documents/") || fail "/ru/documents/ did not answer"
[ -z "$cookies" ] || fail "/ru/documents/ set a cookie on a plain visit"

# An unknown address is still a 404: no capability page catches what the site does not have.
for path in /en/unknown/ /xx/automations/ /en/automations/extra /no-such-page; do
  missing=$(request -o /dev/null -w '%{http_code}' "$base$path") || fail "$path did not answer"
  [ "$missing" = "404" ] || fail "$path answered $missing, not 404"
done

# A page is retrieved, never submitted: every other method is refused, even a conditional one.
posted=$(request -o /dev/null -w '%{http_code} %header{allow}' -X POST "$base/") ||
  fail "a POST did not answer"
[ "$posted" = "405 GET, HEAD" ] || fail "a POST answered '$posted', not 405 with Allow: GET, HEAD"
posted=$(request -o /dev/null -w '%{http_code}' -X POST -H 'If-None-Match: *' "$base/") ||
  fail "a conditional POST did not answer"
[ "$posted" != "304" ] || fail "a conditional POST was answered 304"

# A site that has never had a version renders without one: the mark stands alone, nothing is left
# where the version would be, and the site serves while GitHub is out of reach.
kill "$pid" 2>/dev/null || true
wait "$pid" 2>/dev/null || true
( cd "$work" && exec env -u HOST PORT=0 RELEASE_API="http://127.0.0.1:1/releases/latest" \
  RELEASE_INTERVAL_MS=200 "$binary" ) >"$work/server.log" 2>&1 &
pid=$!

for _ in $(seq 1 40); do
  grep -q 'MahBot landing on ' "$work/server.log" 2>/dev/null && break
  sleep 0.25
done
startup=$(grep -m1 'MahBot landing on ' "$work/server.log" || true)
[ -n "$startup" ] || {
  cat "$work/server.log" >&2
  fail "the artifact did not start without a release"
}
if [[ $startup =~ ^MahBot\ landing\ on\ http://127\.0\.0\.1:([0-9]+)/$ ]]; then
  port=${BASH_REMATCH[1]}
else
  cat "$work/server.log" >&2
  fail "the artifact announced '$startup' without a release"
fi
base="http://127.0.0.1:$port"

body=$(request --fail "$base/en/") || fail "/en/ did not answer without a release"
if has "$body" 'class="release'; then fail "the page named a release the site never saw"; fi
has "$body" 'aria-label="Repository"' || fail "the page lost its repository mark without a release"
has "$body" '</svg></a></header>' || fail "the page left an empty place where a version goes"
if has "$body" '<footer'; then fail "the page still has a footer without a release"; fi
if has "$body" 'MIT OR Apache-2.0'; then fail "the page still mentions the licence without a release"; fi
for _ in $(seq 1 40); do
  grep -q 'release check failed' "$work/server.log" && break
  sleep 0.25
done
grep -q 'release check failed' "$work/server.log" ||
  fail "an unreachable GitHub left no line in the service log"

echo "the compiled artifact ignored a .env in its working directory, served the page itself at / and /en/, /ru/, /es/ in one request, asserted the how section's exact heading and both paragraphs between the install block and What it is, chose the language by precedence and the install command by user agent, negotiated compression for every page, validated and confirmed the exact variant, served the twelve capability pages and varied them by encoding alone, kept a pick on the page it was made on, served the vendored icons with their own types and a day's cache, refused every method but GET and HEAD, wrote the language cookie only on a pick, named the newest release in the top-left corner of every page in every language, rebuilt every page around a new release so no held validator was confirmed, kept the last version and logged the failure when the check failed, and served with the mark alone when it had never had a version"
