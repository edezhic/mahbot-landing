#!/usr/bin/env bash
# Builds the static site and proves a copy served from plain files carries the pages and the icons.
# Usage: dist.sh
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"

fail() { echo "$*"; exit 1; }

source "$root/deploy/http.sh"
source "$root/deploy/pages.sh"

bun build.ts

# The icons are separate files at the root of the site, byte-for-byte the vendored artwork.
for pair in "mb-icon.ico:favicon.ico" "favicon-32.png:favicon-32.png" "apple-touch-icon.png:apple-touch-icon.png"; do
  cmp -s "assets/${pair%%:*}" "dist/${pair#*:}" || fail "dist/${pair#*:} is not assets/${pair%%:*}"
done
expect_png 'the tab icon' dist/favicon-32.png 32x32 6
expect_png 'the Apple touch icon' dist/apple-touch-icon.png 180x180 2

# Every page declares both icons at root-absolute addresses, so the entry, the language pages and the
# twelve capability pages all resolve them.
for page in dist/index.html dist/en/index.html dist/ru/index.html dist/es/index.html; do
  [ -f "$page" ] || fail "$page is missing"
  body=$(<"$page")
  expect_icons_declared "$page" "$body"
done
# The landing pages are one request each: styles and the one copy script travel inside them.
expect_self_contained 'dist/index.html' "$(<dist/index.html)" /en/
for lang in en ru es; do
  expect_self_contained "dist/$lang/index.html" "$(<"dist/$lang/index.html")" "/$lang/"
done
for address in "${pages[@]}"; do
  page="dist/$address/index.html"
  [ -f "$page" ] || fail "$page is missing"
  body=$(<"$page")
  expect_icons_declared "$page" "$body"
  expect_self_contained "$page" "$body" "/$address/" 0
done

# The MCP client document names a production address, so a copy of it on any other host would name the
# wrong client: it is never part of the build output. The beacon's document is a file on the machine
# that runs the beacon, not a file this repository or its build holds.
[ ! -e dist/mcp-client.json ] || fail "dist/mcp-client.json must not be part of the build"
[ ! -e dist/beacon.json ] || fail "dist/beacon.json must not be part of the build"

# Serve dist/ as plain files with Bun — the only runtime the project requires — and fetch every page
# and icon the site publishes, so a missing copy cannot pass unnoticed. Plain files serve a directory
# by its slashed address; the unslashed form is the server's, and smoke.sh checks it.
log=$(mktemp)
bun -e 'const s = Bun.serve({ port: 0, hostname: "127.0.0.1", routes: { "/*": { dir: "dist" } } }); console.log(s.port);' \
  >"$log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; rm -f "$log"' EXIT

port=""
for _ in $(seq 1 40); do
  port=$(grep -m1 -E '^[0-9]+$' "$log" || true)
  [ -n "$port" ] && break
  sleep 0.25
done
[ -n "$port" ] || { cat "$log" >&2; fail "the plain-file server did not start"; }

paths=(/ /en/ /ru/ /es/ /favicon.ico /favicon-32.png /apple-touch-icon.png)
for address in "${pages[@]}"; do paths+=("/$address/"); done

for path in "${paths[@]}"; do
  code=$(curl --silent --show-error --max-time 10 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port$path") ||
    fail "$path did not answer from plain files"
  [ "$code" = 200 ] || fail "$path answered $code from plain files, not 200"
done

echo "dist/: the entry, /en/, /ru/, /es/ and the twelve capability pages carry their styles inside them, the landing pages their one script, and every page declares both icons; every page and icon answers from plain files, and neither the MCP client document nor the beacon's document is part of the build"