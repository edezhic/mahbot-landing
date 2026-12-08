#!/usr/bin/env bash
# Starts the compiled artifact on a port the operating system picks and checks the entry, the pages,
# the icons, compression, validators, the one response that writes a cookie, the MCP client document
# the site passes through from the product's repository, the beacon's document the site reads from a
# file on the machine, and what a new release and a failed release check do to the validators.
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

source "$(dirname "${BASH_SOURCE[0]}")/http.sh"
source "$(dirname "${BASH_SOURCE[0]}")/pages.sh"

# A .env in the working directory must not override the environment: the artifact is compiled with
# --no-compile-autoload-dotenv, and its startup line names the host and port it actually bound.
printf 'PORT=8796\nHOST=0.0.0.0\n' > "$work/.env"

# The release check is driven against a stub, so the rebuild a new release causes and what a failed
# check does are deterministic and offline. The stub answers with the status and the body its files
# hold, read afresh on every request: the release's and the MCP client document's. It starts failing,
# so the site starts with no version and the arrival of the first release is a change the validators
# show; the document starts missing, as it is in the product repository today.
mkdir "$work/stub"

# The stub reads its files on every request, so a file is replaced by a rename: the site must never
# see a truncated status or an empty body, which would be a failure it would rightly report.
publish() { # <file>; the content on stdin
  cat > "$work/stub/.$1.tmp"
  mv "$work/stub/.$1.tmp" "$work/stub/$1"
}

printf '500\n' | publish status
publish body <<'JSON'
{"tag_name":"v9.9.9","html_url":"https://github.com/edezhic/mahbot/releases/tag/v9.9.9"}
JSON
printf '404\n' | publish mcp-status
# A placeholder, never served: the stub answers 404 until the document is published below.
publish mcp-body <<'JSON'
{"client_id":"not published yet"}
JSON
(
  cd "$work/stub"
  exec bun -e '
    const server = Bun.serve({
      port: 0,
      hostname: "127.0.0.1",
      async fetch(request) {
        const prefix = new URL(request.url).pathname === "/mcp-client.json" ? "mcp-" : "";
        const status = Number((await Bun.file(prefix + "status").text()).trim());
        // The body is the file itself, so the bytes a client receives can be compared with it.
        return new Response(Bun.file(prefix + "body"), {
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
  RELEASE_INTERVAL_MS=200 MCP_CLIENT_URL="http://127.0.0.1:$stub_port/mcp-client.json" \
  MCP_CLIENT_INTERVAL_MS=200 BEACON_FILE="$work/beacon.json" "$binary" ) >"$work/server.log" 2>&1 &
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

# The Windows user agent is named once: the install variant it selects has a validator of its own.
windows='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36'

# The product has not published the MCP client document yet: the address is not there, answers 404
# rather than a redirect or an empty document, and says that 404 must not be cached, so the moment the
# file appears a client sees it. Only the exact path is the document.
missing=$(request -o /dev/null -w '%{http_code} %{redirect_url} %header{cache-control}' "$base/mcp-client.json") ||
  fail "/mcp-client.json did not answer"
[ "$missing" = "404  no-cache" ] || fail "/mcp-client.json answered '$missing' before the document existed"
for path in /mcp-client.json/ /mcp-client.json/extra; do
  missing=$(request -o /dev/null -w '%{http_code}' "$base$path") || fail "$path did not answer"
  [ "$missing" = "404" ] || fail "$path answered $missing, not 404"
done

# The first release reaches the site shortly after it starts serving, and every page is rebuilt around
# it. Waiting for the validator to move means every validator below is measured on settled pages, and
# the rebuild cannot land between two requests of a check.
settled=$(header_of etag -H 'Accept-Encoding: br' "$base/en/") || fail "/en/ did not answer"
[ -n "$settled" ] || fail "/en/ sent no ETag"
printf '200\n' | publish status
for _ in $(seq 1 80); do
  etag=$(header_of etag -H 'Accept-Encoding: br' "$base/en/") || fail "/en/ did not answer"
  [ "$etag" != "$settled" ] && break
  sleep 0.25
done
[ "$etag" != "$settled" ] || fail "the stub's release never reached the site"

# The entry serves the page itself, not a redirect: a first-time visitor gets English.
entry=$(request -o "$work/entry.html" -w '%{http_code}' "$base/") || fail "$base/ did not answer"
[ "$entry" = "200" ] || fail "/ answered '$entry', not 200"
location=$(header_of location "$base/") || fail "/ did not answer"
[ -z "$location" ] || fail "/ sent Location '$location'; the entry must answer with the page"
body=$(<"$work/entry.html")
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
# holds is no longer confirmed. The validators of all fifteen pages are held before the change, and
# each page is then polled until the validator it held stops being confirmed.
addresses=(en ru es "${pages[@]}")
held=()
for address in "${addresses[@]}"; do
  etag=$(header_of etag -H 'Accept-Encoding: br' "$base/$address/") || fail "/$address/ did not answer"
  held+=("$etag")
done
publish body <<'JSON'
{"tag_name":"v9.9.10","html_url":"https://github.com/edezhic/mahbot/releases/tag/v9.9.10"}
JSON
for index in "${!addresses[@]}"; do
  address=${addresses[$index]}
  status=""
  for _ in $(seq 1 80); do
    status=$(request --fail -o /dev/null -w '%{http_code}' -H 'Accept-Encoding: br' \
      -H "If-None-Match: ${held[$index]}" "$base/$address/") || fail "/$address/ did not answer"
    [ "$status" = "200" ] && break
    sleep 0.25
  done
  [ "$status" = "200" ] ||
    fail "/$address/ answered $status to the validator it held before the release changed"
done
expect_confirmation '/en/' -H 'Accept-Encoding: br' "$base/en/"

# A failed check keeps the version it last saw, says so in the log, and never stops the site: the
# pages are not rebuilt, so the validator does not move, and the site keeps answering. The log is read
# from where this step leaves it, because the stub failed once before the first release.
kept=$(header_of etag -H 'Accept-Encoding: br' "$base/en/") || fail "/en/ did not answer"
mark=$(wc -c < "$work/server.log")
printf '500\n' | publish status
sleep 1
status=$(request --fail -o /dev/null -w '%{http_code}' "$base/en/") || fail "/en/ did not answer"
[ "$status" = "200" ] || fail "/en/ answered $status after a failed check"
etag=$(header_of etag -H 'Accept-Encoding: br' "$base/en/") || fail "/en/ did not answer"
[ "$etag" = "$kept" ] || fail "a failed check rebuilt the pages"
logged() { tail -c "+$((mark + 1))" "$work/server.log" | grep -q 'release check failed'; }
for _ in $(seq 1 40); do
  logged && break
  sleep 0.25
done
logged || fail "a failed check left no line in the service log"

# The document is the product's file, passed through untouched: published in the stub now, it appears
# at the address on the site's own refresh with the same bytes — same length, same newlines, same
# non-ASCII characters — as application/json with no parameter, and with a validator.
publish mcp-body <<'JSON'
{"client_id":"https://mahbot.com/mcp-client.json","client_name":"MahBot — помощник","redirect_uris":["http://127.0.0.1:33418/callback"],"token_endpoint_auth_method":"none"}
JSON
printf '200\n' | publish mcp-status
served=""
for _ in $(seq 1 80); do
  served=$(request -o /dev/null -w '%{http_code}' "$base/mcp-client.json") || fail "/mcp-client.json did not answer"
  [ "$served" = "200" ] && break
  sleep 0.25
done
[ "$served" = "200" ] || fail "/mcp-client.json answered $served after the document was published"

# The absence was one state change, so it is one line in the log, not one per attempt.
absent=$(grep -c 'mcp-client.json unavailable' "$work/server.log" || true)
[ "$absent" = "1" ] || fail "the absent document was logged $absent times, not once"

answered=$(request -o /dev/null -w '%{http_code} %{content_type} %{redirect_url} %header{cache-control}' \
  "$base/mcp-client.json") || fail "/mcp-client.json did not answer"
[ "$answered" = "200 application/json  public, max-age=120" ] || fail "/mcp-client.json answered '$answered'"
request --fail -o "$work/mcp-client.json" "$base/mcp-client.json" || fail "/mcp-client.json did not answer"
cmp -s "$work/mcp-client.json" "$work/stub/mcp-body" ||
  fail "the document served is not the repository's file, byte for byte"
cp "$work/stub/mcp-body" "$work/published.json"

# Only the exact path is the document, now that there is one to serve.
for path in /mcp-client.json/ /mcp-client.json/extra; do
  missing=$(request -o /dev/null -w '%{http_code}' "$base$path") || fail "$path did not answer"
  [ "$missing" = "404" ] || fail "$path answered $missing, not 404"
done

# The document is the product's, not the site's: it is not cross-origin content and belongs to no
# language, so it carries no CORS header and a stored pick leaves it alone.
etag=$(header_of etag "$base/mcp-client.json") || fail "/mcp-client.json did not answer"
[ -n "$etag" ] || fail "/mcp-client.json sent no ETag"
expect_header '/mcp-client.json' access-control-allow-origin '' "$base/mcp-client.json"
picked=$(header_of etag -H 'Cookie: lang-choice=ru' -H 'Accept-Language: ru' "$base/mcp-client.json") ||
  fail "/mcp-client.json did not answer with a stored pick"
[ "$picked" = "$etag" ] || fail "a stored language pick changed the document"

# A repeat request is confirmed with an empty 304 that still describes the body.
confirmed=$(request -o /dev/null -w '%{http_code} %{size_download} %header{etag} %header{content-type}' \
  -H "If-None-Match: $etag" "$base/mcp-client.json") || fail "/mcp-client.json did not answer"
[ "$confirmed" = "304 0 $etag application/json" ] ||
  fail "/mcp-client.json answered '$confirmed' to its own validator, not 304 with no body"

# A change in the repository reaches the address on the site's own refresh, with nobody touching the
# site, and the validator moves with the bytes.
publish mcp-body <<'JSON'
{"client_id":"https://mahbot.com/mcp-client.json","client_name":"MahBot — помощник","redirect_uris":["http://127.0.0.1:33419/callback"],"token_endpoint_auth_method":"none"}
JSON
for _ in $(seq 1 80); do
  request --fail -o "$work/mcp-client.json" "$base/mcp-client.json" || fail "/mcp-client.json did not answer"
  cmp -s "$work/mcp-client.json" "$work/stub/mcp-body" && break
  sleep 0.25
done
cmp -s "$work/mcp-client.json" "$work/stub/mcp-body" ||
  fail "a change in the repository never reached the address"
moved=$(header_of etag "$base/mcp-client.json") || fail "/mcp-client.json did not answer"
[ "$moved" != "$etag" ] || fail "the document's validator did not move with its bytes"
cp "$work/stub/mcp-body" "$work/published.json"

# A 404 from the file host — the file moved, or was never there — is a failed fetch, not a reason to
# drop the copy: the failure is logged once more, and the last good bytes keep being served.
printf '404\n' | publish mcp-status
absent_is() { [ "$(grep -c 'mcp-client.json unavailable' "$work/server.log" || true)" = "$1" ]; }
served_is() { [ "$(grep -c ' bytes$' "$work/server.log" || true)" = "$1" ]; }
for _ in $(seq 1 40); do
  absent_is 2 && break
  sleep 0.25
done
absent_is 2 || fail "a 404 from the file host was not logged as a failed fetch"
status=$(request -o /dev/null -w '%{http_code}' "$base/mcp-client.json") || fail "/mcp-client.json did not answer"
[ "$status" = "200" ] || fail "/mcp-client.json answered $status after a 404 from the file host"
request --fail -o "$work/mcp-client.json" "$base/mcp-client.json" || fail "/mcp-client.json did not answer"
cmp -s "$work/mcp-client.json" "$work/published.json" || fail "a failed fetch replaced the document"

# The file host answering again recovers the copy, and an empty body is a failed fetch too, not an
# empty document: the last good bytes keep being served.
printf '200\n' | publish mcp-status
for _ in $(seq 1 40); do
  served_is 3 && break
  sleep 0.25
done
served_is 3 || fail "the file host answering again was not logged as a recovery"
printf '' | publish mcp-body
for _ in $(seq 1 40); do
  absent_is 3 && break
  sleep 0.25
done
absent_is 3 || fail "an empty document was not treated as a failed fetch"
request --fail -o "$work/mcp-client.json" "$base/mcp-client.json" || fail "/mcp-client.json did not answer"
cmp -s "$work/mcp-client.json" "$work/published.json" || fail "an empty document replaced the copy"

# The beacon's document is written by the beacon's own deployment to a file on this machine, not by
# this site: with no file yet, the address is not there, answers 404 rather than a redirect or an
# empty document, and says no cache may keep that answer, so the moment the file appears a client
# sees it.
beacon_file="$work/beacon.json"
missing=$(request -o /dev/null -w '%{http_code} %{redirect_url} %header{cache-control}' "$base/beacon.json") ||
  fail "/beacon.json did not answer"
[ "$missing" = "404  no-store" ] || fail "/beacon.json answered '$missing' before the file existed"

# The beacon's deployment writes the file by a rename, so a request never sees a half-written one.
publish_beacon() { cat > "$beacon_file.tmp" && mv "$beacon_file.tmp" "$beacon_file"; }
absent_beacon_is() { [ "$(grep -c 'beacon.json absent' "$work/server.log" || true)" = "$1" ]; }
published_is() { [ "$(grep -c 'beacon.json published' "$work/server.log" || true)" = "$1" ]; }
rotated_is() { [ "$(grep -c 'beacon.json fingerprint changed' "$work/server.log" || true)" = "$1" ]; }

# The absence is a state, not an event: asking again adds no line, so a machine without a beacon
# leaves one line rather than one per request.
for _ in 1 2 3; do
  request -o /dev/null "$base/beacon.json" || fail "/beacon.json did not answer"
done
absent_beacon_is 1 || fail "the absent document was not logged exactly once"

# The bytes are the file's, passed through untouched: nothing is re-serialised, re-indented, given a
# byte-order mark or a newline. Written without a trailing newline, so an added one would show.
printf '%s' '{"address":"178.62.30.96:4433","fingerprint":"3f1c0a9b7d2e4f5061728394a5b6c7d8e9f0a1b2c3d4e5f60718293a4b5c6d7e"}' |
  publish_beacon
answered=$(request -o /dev/null -w '%{http_code} %{content_type} %{redirect_url} %header{cache-control}' \
  "$base/beacon.json") || fail "/beacon.json did not answer"
[ "$answered" = "200 application/json  public, max-age=60" ] || fail "/beacon.json answered '$answered'"

# The bytes a client receives are the file's even when it offers an encoding: the document is never
# re-encoded, because a reader compares its bytes with the fingerprint it names.
request --fail -H 'Accept-Encoding: br, gzip' -o "$work/served-beacon.json" "$base/beacon.json" ||
  fail "/beacon.json did not answer"
cmp -s "$work/served-beacon.json" "$beacon_file" || fail "the document served is not the file's bytes"
expect_header '/beacon.json' content-encoding '' -H 'Accept-Encoding: br, gzip' "$base/beacon.json"
expect_header '/beacon.json' x-content-type-options nosniff "$base/beacon.json"
expect_header '/beacon.json' vary '' "$base/beacon.json"

# Only the exact path is the document, now that there is one to serve.
for path in /beacon.json/ /beacon.json/extra; do
  missing=$(request -o /dev/null -w '%{http_code}' "$base$path") || fail "$path did not answer"
  [ "$missing" = "404" ] || fail "$path answered $missing, not 404"
done

# The document is the beacon's, not the site's: it belongs to no language and carries no CORS header.
etag=$(header_of etag "$base/beacon.json") || fail "/beacon.json did not answer"
[ -n "$etag" ] || fail "/beacon.json sent no ETag"
expect_header '/beacon.json' access-control-allow-origin '' "$base/beacon.json"
picked=$(header_of etag -H 'Cookie: lang-choice=ru' -H 'Accept-Language: ru' "$base/beacon.json") ||
  fail "/beacon.json did not answer with a stored pick"
[ "$picked" = "$etag" ] || fail "a stored language pick changed the document"

# A repeat request is confirmed with an empty 304 that still describes the body.
confirmed=$(request -o /dev/null -w '%{http_code} %{size_download} %header{etag} %header{content-type} %header{cache-control}' \
  -H "If-None-Match: $etag" "$base/beacon.json") || fail "/beacon.json did not answer"
[ "$confirmed" = "304 0 $etag application/json public, max-age=60" ] ||
  fail "/beacon.json answered '$confirmed' to its own validator, not 304 with no body"
published_is 1 || fail "an unchanged document was logged as published again"

# The file is read again when it changes, so a rotation reaches the address with nobody touching the
# site, and the validator moves with the bytes.
publish_beacon <<'JSON'
{"address":"178.62.30.96:4433","fingerprint":"9e8d7c6b5a4f3e2d1c0b9a8f7e6d5c4b3a2f1e0d9c8b7a6f5e4d3c2b1a0f9e8d","updated":"2026-12-09"}
JSON
request --fail -o "$work/served-beacon.json" "$base/beacon.json" || fail "/beacon.json did not answer"
cmp -s "$work/served-beacon.json" "$beacon_file" || fail "a change to the file never reached the address"
moved=$(header_of etag "$base/beacon.json") || fail "/beacon.json did not answer"
[ "$moved" != "$etag" ] || fail "the document's validator did not move with its bytes"
rotated_is 1 || fail "a changed fingerprint was not logged as a change"

# A file that is gone is a document that is gone: the copy read before it must not outlive it, and
# the answer must not be stored, so the file's return is seen at once.
rm -f "$beacon_file"
missing=$(request -o /dev/null -w '%{http_code} %header{cache-control}' "$base/beacon.json") ||
  fail "/beacon.json did not answer after the file was removed"
[ "$missing" = "404 no-store" ] || fail "/beacon.json answered '$missing' after the file was removed"
absent_beacon_is 2 || fail "the document's disappearance was not logged as a change"

# A file that cannot be read is no document either: something in its place that is not a file at all
# is refused rather than served.
mkdir "$beacon_file"
missing=$(request -o /dev/null -w '%{http_code} %header{cache-control}' "$base/beacon.json") ||
  fail "/beacon.json did not answer for an unreadable file"
[ "$missing" = "404 no-store" ] || fail "/beacon.json answered '$missing' for an unreadable file"
rmdir "$beacon_file"

# A file that is not the object the beacon writes is no document at all, and no last-known-good copy
# stands in for it: an empty object, a list, a missing or mistyped field and a broken file all answer
# 404, and that 404 is never stored.
for broken in '{}' '[]' 'null' 'not json' '{"fingerprint":"3f1c"}' '{"address":1,"fingerprint":"3f1c"}'; do
  printf '%s' "$broken" | publish_beacon
  missing=$(request -o /dev/null -w '%{http_code} %header{cache-control}' "$base/beacon.json") ||
    fail "/beacon.json did not answer for '$broken'"
  [ "$missing" = "404 no-store" ] || fail "/beacon.json answered '$missing' for '$broken'"
done
# Bytes that are not UTF-8 are not a document either: the decoder refuses them rather than guessing.
printf '{"address":"\xff","fingerprint":"3f1c"}' | publish_beacon
missing=$(request -o /dev/null -w '%{http_code}' "$base/beacon.json") ||
  fail "/beacon.json did not answer for invalid bytes"
[ "$missing" = "404" ] || fail "/beacon.json answered $missing for invalid bytes"

# The file's return is seen at once, without a restart, and the bytes are again the file's.
publish_beacon <<'JSON'
{"address":"178.62.30.96:4433","fingerprint":"9e8d7c6b5a4f3e2d1c0b9a8f7e6d5c4b3a2f1e0d9c8b7a6f5e4d3c2b1a0f9e8d","updated":"2026-12-09"}
JSON
served=$(request -o /dev/null -w '%{http_code}' "$base/beacon.json") || fail "/beacon.json did not answer"
[ "$served" = "200" ] || fail "/beacon.json answered $served after the file was written again"
request --fail -o "$work/served-beacon.json" "$base/beacon.json" || fail "/beacon.json did not answer"
cmp -s "$work/served-beacon.json" "$beacon_file" || fail "the document served is not the file's bytes"
published_is 2 || fail "the document's return was not logged as a change"

# One line per state change and none per request, and no line ends with a byte count — the smoke run
# counts the lines that do to follow the client document.
absent_beacon_is 2 || fail "the absent document was not logged once per state change"
served_is 3 || fail "the beacon's log lines changed the byte-count lines"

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
  expect_self_contained "/$lang/" "$body" "/$lang/"
  expect_icons_declared "/$lang/" "$body"
done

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

landed=$(request -o /dev/null -w '%{http_code} %{redirect_url}' "$base/es/software/?lang=es") ||
  fail "a pick on the software page did not answer"
[ "$landed" = "302 $base/es/software/" ] || fail "a pick on the software page answered '$landed'"
landed=$(request --fail --location "$base/es/software/?lang=es") || fail "a pick did not land on a page"
case $landed in
  *'<html lang="es"'*) ;;
  *) fail "a pick on the software page did not land on its Spanish version" ;;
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

# A site whose release check has never succeeded still serves: with GitHub out of reach it starts,
# answers the page, and leaves the failure in the service log. The document's source is out of reach
# too, so the address answers 404 until a fetch succeeds — the one case a good copy can be missing.
kill "$pid" 2>/dev/null || true
wait "$pid" 2>/dev/null || true
( cd "$work" && exec env -u HOST PORT=0 RELEASE_API="http://127.0.0.1:1/releases/latest" \
  MCP_CLIENT_URL="http://127.0.0.1:1/mcp-client.json" RELEASE_INTERVAL_MS=200 \
  MCP_CLIENT_INTERVAL_MS=200 BEACON_FILE="$work/no-beacon.json" "$binary" ) >"$work/server.log" 2>&1 &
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

status=$(request --fail -o /dev/null -w '%{http_code}' "$base/en/") || fail "/en/ did not answer without a release"
[ "$status" = "200" ] || fail "/en/ answered $status without a release"
missing=$(request -o /dev/null -w '%{http_code} %header{cache-control}' "$base/mcp-client.json") ||
  fail "/mcp-client.json did not answer without a document"
[ "$missing" = "404 no-cache" ] || fail "/mcp-client.json answered '$missing' with its source out of reach"
for _ in $(seq 1 40); do
  grep -q 'release check failed' "$work/server.log" && break
  sleep 0.25
done
grep -q 'release check failed' "$work/server.log" ||
  fail "an unreachable GitHub left no line in the service log"
for _ in $(seq 1 40); do
  grep -q 'mcp-client.json unavailable' "$work/server.log" && break
  sleep 0.25
done
grep -q 'mcp-client.json unavailable' "$work/server.log" ||
  fail "an unreachable file host left no line in the service log"

# A restart fetches the document at once rather than on the first interval: the interval here is a
# minute, and the address answers within seconds of the startup line.
publish mcp-body < "$work/published.json"
kill "$pid" 2>/dev/null || true
wait "$pid" 2>/dev/null || true
( cd "$work" && exec env -u HOST PORT=0 RELEASE_API="http://127.0.0.1:1/releases/latest" \
  MCP_CLIENT_URL="http://127.0.0.1:$stub_port/mcp-client.json" RELEASE_INTERVAL_MS=200 \
  MCP_CLIENT_INTERVAL_MS=60000 BEACON_FILE="$work/no-beacon.json" "$binary" ) >"$work/server.log" 2>&1 &
pid=$!

for _ in $(seq 1 40); do
  grep -q 'MahBot landing on ' "$work/server.log" 2>/dev/null && break
  sleep 0.25
done
startup=$(grep -m1 'MahBot landing on ' "$work/server.log" || true)
if [[ $startup =~ ^MahBot\ landing\ on\ http://127\.0\.0\.1:([0-9]+)/$ ]]; then
  base="http://127.0.0.1:${BASH_REMATCH[1]}"
else
  cat "$work/server.log" >&2
  fail "the artifact did not start for the restart check"
fi
served=""
for _ in $(seq 1 20); do
  served=$(request -o /dev/null -w '%{http_code}' "$base/mcp-client.json") || fail "/mcp-client.json did not answer"
  [ "$served" = "200" ] && break
  sleep 0.25
done
[ "$served" = "200" ] || fail "a restart answered $served, not the document fetched at once"
request --fail -o "$work/mcp-client.json" "$base/mcp-client.json" || fail "/mcp-client.json did not answer"
cmp -s "$work/mcp-client.json" "$work/published.json" ||
  fail "a restart served something other than the repository's file"

echo "the compiled artifact ignored a .env in its working directory, served the page itself at / and /en/, /ru/, /es/ in one request, chose the language by precedence, negotiated compression for every page, validated and confirmed the exact variant, served the twelve capability pages and varied them by encoding alone, kept a pick on the page it was made on, served the vendored icons with their own types and a day's cache, refused every method but GET and HEAD, wrote the language cookie only on a pick, rebuilt every page around a new release so no held validator was confirmed, kept the last version and logged the failure when the check failed, passed the product's MCP client document through at /mcp-client.json byte for byte with a validator, kept it through a 404 and an empty body, fetched it at once on a restart, published the beacon's document at /beacon.json from the file on the machine byte for byte and never re-encoded, followed a rotation without a restart, answered 404 with no-store while that file was missing, unusable or gone and logged each state change once, and started and served with GitHub out of reach"
