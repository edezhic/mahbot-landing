#!/usr/bin/env bash
# Starts the compiled artifact with no environment and checks its default port and pages.
# Usage: smoke.sh <binary>
set -euo pipefail

binary=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
port=8794
work=$(mktemp -d)
pid=""

cleanup() {
  if [ -n "$pid" ]; then
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  fi
  rm -rf "$work"
}
trap cleanup EXIT

# The verdict is one line on stdout, so the workflow can report it whether the check passed or
# failed; diagnostics go to stderr with the step log.
fail() { echo "$*"; exit 1; }

# A .env in the working directory must not override the defaults: the artifact is
# compiled with --no-compile-autoload-dotenv.
printf 'PORT=8796\nHOST=0.0.0.0\n' > "$work/.env"

( cd "$work" && exec env -u PORT -u HOST "$binary" ) >"$work/server.log" 2>&1 &
pid=$!

for _ in $(seq 1 40); do
  curl -fs -o /dev/null --max-time 2 "http://127.0.0.1:$port/en/" 2>/dev/null && break
  sleep 0.25
done

curl -fsS -o /dev/null --max-time 2 "http://127.0.0.1:$port/en/" || {
  cat "$work/server.log" >&2
  fail "the artifact did not answer on 127.0.0.1:$port"
}

entry=$(curl -sS -o /dev/null -w '%{http_code} %{redirect_url}' "http://127.0.0.1:$port/")
[ "$entry" = "302 http://127.0.0.1:$port/en/" ] || fail "/ answered $entry"

for lang in en ru es; do
  body=$(curl -fsS "http://127.0.0.1:$port/$lang/") || fail "/$lang/ did not answer"
  case $body in *"<html lang=\"$lang\""*) ;; *) fail "/$lang/ did not carry lang=$lang" ;; esac
  case $body in *MahBot*) ;; *) fail "/$lang/ did not carry the wordmark" ;; esac
done

css=$(curl -sS -o /dev/null -w '%{http_code} %{content_type}' "http://127.0.0.1:$port/styles.css")
case $css in "200 text/css"*) ;; *) fail "/styles.css answered $css" ;; esac

missing=$(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/no-such-page")
[ "$missing" = "404" ] || fail "a missing path answered $missing"

echo "the compiled artifact served /, /en/, /ru/, /es/ and /styles.css"
