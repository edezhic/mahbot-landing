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
for pair in "${icon_manifest[@]}"; do
  cmp -s "assets/${pair#*:}" "dist/${pair%%:*}" || fail "dist/${pair%%:*} is not assets/${pair#*:}"
done
expect_png 'the tab icon' dist/favicon-32.png 32x32 6
expect_png 'the Apple touch icon' dist/apple-touch-icon.png 180x180 2

# Every page declares both icons at root-absolute addresses and travels as one request: styles inside
# it, the copy script on the landing pages alone.
check_page() { # <file> <canonical path> <scripts>
  local file=$1 path=$2 scripts=$3 body
  [ -f "$file" ] || fail "$file is missing"
  body=$(<"$file")
  expect_icons_declared "$file" "$body"
  expect_self_contained "$file" "$body" "$path" "$scripts"
}
check_page dist/index.html /en/ 1
for lang in en ru es; do check_page "dist/$lang/index.html" "/$lang/" 1; done
for address in "${pages[@]}"; do check_page "dist/$address/index.html" "/$address/" 0; done

# The MCP client document names a production address, so a copy of it on any other host would name the
# wrong client: it is never part of the build output. The beacon's document is a file on the machine
# that runs the beacon, not a file this repository or its build holds.
[ ! -e dist/mcp-client.json ] || fail "dist/mcp-client.json must not be part of the build"
[ ! -e dist/beacon.json ] || fail "dist/beacon.json must not be part of the build"

# Serve dist/ as plain files with Bun — the only runtime the project requires — and fetch every page
# and icon the site publishes, so a missing copy cannot pass unnoticed. Plain files serve a directory
# by its slashed address; the unslashed capability form is the server's, and smoke.sh checks it.
log=$(mktemp)
bun -e 'const s = Bun.serve({ port: 0, hostname: "127.0.0.1", routes: { "/*": { dir: "dist" } } }); console.log(s.port);' \
  >"$log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true; rm -f "$log"' EXIT

port=$(await_port "$log" '^([0-9]+)$') || { cat "$log" >&2; fail "the plain-file server did not start"; }

paths=(/ /en/ /ru/ /es/ /favicon.ico /favicon-32.png /apple-touch-icon.png)
for address in "${pages[@]}"; do paths+=("/$address/"); done

for path in "${paths[@]}"; do
  expect_reply "$path from plain files" 200 '%{http_code}' "http://127.0.0.1:$port$path"
done

echo "dist/: the entry, /en/, /ru/, /es/ and the twelve capability pages carry their styles inside them, the landing pages their one script, and every page declares both icons; every page and icon answers from plain files, and neither the MCP client document nor the beacon's document is part of the build"