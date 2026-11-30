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

# The language cookie is a session preference written only by a pick in the switcher: a page view
# must never set it, and a stored pick must not override an address the visitor asked for.
set_cookie() { curl -sS -o /dev/null -D - "$@" | tr -d '\r' | grep -i '^set-cookie:' || true; }
entry_of() { curl -sS -o /dev/null -w '%{redirect_url}' "$@"; }

for lang in en ru es; do
  [ -z "$(set_cookie "http://127.0.0.1:$port/$lang/")" ] || fail "/$lang/ set a cookie on a plain visit"
done
[ -z "$(set_cookie "http://127.0.0.1:$port/")" ] || fail "/ set a cookie on a plain visit"

picked=$(curl -sS -o /dev/null -w '%{http_code} %{redirect_url} %header{cache-control}' "http://127.0.0.1:$port/ru/?lang=ru")
[ "$picked" = "302 http://127.0.0.1:$port/ru/ no-store" ] || fail "a pick answered '$picked'"

cookie=$(set_cookie "http://127.0.0.1:$port/ru/?lang=ru")
[ "${cookie#*: }" = "lang-choice=ru; Path=/; Secure; HttpOnly; SameSite=Lax" ] ||
  fail "a pick wrote '$cookie', not the session cookie with Path=/, Secure, HttpOnly and SameSite=Lax"

[ "$(entry_of -H 'Cookie: lang-choice=ru' "http://127.0.0.1:$port/")" = "http://127.0.0.1:$port/ru/" ] ||
  fail "the entry ignored the stored pick"
[ "$(entry_of -H 'Cookie: lang-choice=ru' -H 'Accept-Language: es' "http://127.0.0.1:$port/")" = "http://127.0.0.1:$port/ru/" ] ||
  fail "the browser's language beat the stored pick"
[ "$(entry_of -H 'Cookie: lang=ru' -H 'Accept-Language: es' "http://127.0.0.1:$port/")" = "http://127.0.0.1:$port/es/" ] ||
  fail "a lang cookie from an older version still chose the language"
[ "$(entry_of -H 'Accept-Language: ru-RU,ru;q=0.9' "http://127.0.0.1:$port/")" = "http://127.0.0.1:$port/ru/" ] ||
  fail "the entry ignored the browser's language"
[ "$(entry_of -H 'Accept-Language:' "http://127.0.0.1:$port/")" = "http://127.0.0.1:$port/en/" ] ||
  fail "the entry did not fall back to English"

# An explicit address wins over a stored pick, and a marker naming another language moves nobody.
body=$(curl -fsS -H 'Cookie: lang-choice=es' "http://127.0.0.1:$port/ru/?lang=es") ||
  fail "/ru/ with a stored es pick did not answer"
case $body in *'<html lang="ru"'*) ;; *) fail "a stored pick or a mismatched marker left /ru/" ;; esac
[ -z "$(set_cookie -H 'Cookie: lang-choice=es' "http://127.0.0.1:$port/ru/?lang=es")" ] ||
  fail "a mismatched marker wrote a cookie"

landed=$(curl -fsS -L "http://127.0.0.1:$port/ru/?lang=ru") || fail "a pick did not land on a page"
case $landed in *'<html lang="ru"'*) ;; *) fail "a pick did not land on the Russian page" ;; esac

entry_vary=$(curl -sS -o /dev/null -w '%header{vary}' "http://127.0.0.1:$port/")
for header in Cookie Accept-Language; do
  case $entry_vary in *"$header"*) ;; *) fail "/ did not declare Vary: $header, got '$entry_vary'" ;; esac
done

for lang in en ru es; do
  body=$(curl -fsS "http://127.0.0.1:$port/$lang/") || fail "/$lang/ did not answer"
  case $body in *"<html lang=\"$lang\""*) ;; *) fail "/$lang/ did not carry lang=$lang" ;; esac
  case $body in *MahBot*) ;; *) fail "/$lang/ did not name MahBot" ;; esac
done

# The install block follows the user agent: one command for a desktop, both when the system is not
# confidently a desktop. A wrong guess hides the command the visitor needs, so every case is checked.
has() { printf '%s' "$1" | grep -Fq -- "$2"; }

page_for() { # <user agent; empty means none>
  if [ -n "$1" ]; then curl -fsS -A "$1" "http://127.0.0.1:$port/en/"; else curl -fsS -H 'User-Agent:' "http://127.0.0.1:$port/en/"; fi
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

expect_one Windows 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36' 'install.ps1' 'install.sh'
expect_one 'desktop macOS' 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15' 'install.sh' 'install.ps1'
expect_one 'desktop Linux' 'Mozilla/5.0 (X11; Ubuntu; Linux x86_64; rv:126.0) Gecko/20100101 Firefox/126.0' 'install.sh' 'install.ps1'
expect_both Android 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Mobile Safari/537.36'
expect_both iOS 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1'
expect_both iPad 'Mozilla/5.0 (iPad; CPU OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1'
expect_both Googlebot 'Mozilla/5.0 (Linux; Android 6.0.1; Nexus 5X Build/MMB29P) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Mobile Safari/537.36 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)'
expect_both 'an unknown' 'Mozilla/5.0 (X11; FreeBSD amd64)'
expect_both 'a missing' ''

vary=$(curl -sS -o /dev/null -w '%header{vary}' "http://127.0.0.1:$port/en/")
case $vary in *User-Agent*) ;; *) fail "/en/ did not declare Vary: User-Agent, got '$vary'" ;; esac

# Declared as client-dependent, but not made uncacheable: repeat visits must stay cheap.
cache=$(curl -sS -o /dev/null -w '%header{cache-control}' "http://127.0.0.1:$port/en/")
[ "$cache" = "private, no-cache" ] || fail "/en/ answered Cache-Control '$cache', not private, no-cache"

css=$(curl -sS -o /dev/null -w '%{http_code} %{content_type}' "http://127.0.0.1:$port/styles.css")
case $css in "200 text/css"*) ;; *) fail "/styles.css answered $css" ;; esac

missing=$(curl -sS -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/no-such-page")
[ "$missing" = "404" ] || fail "a missing path answered $missing"

echo "the compiled artifact served /, /en/, /ru/, /es/ and /styles.css, chose the install command by user agent, and wrote the language cookie only on a pick"
