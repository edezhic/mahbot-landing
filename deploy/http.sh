# Shared shell helpers for the deploy checks, sourced by deploy/smoke.sh, deploy/verify.sh and deploy/dist.sh.
# Each sourcing script defines its own fail(), which the helpers call, resolved at call time.

# The repository this file belongs to: the script guard compares a page with its one source.
guard_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

request() { curl --silent --show-error --max-time 30 "$@"; }

# Repeats a test until it passes or a twenty-second deadline passes; a request already in flight when
# the deadline hits still finishes, so the bound is the deadline plus one attempt.
until_true() { # <command...>
  local deadline=$((SECONDS + 20))
  while [ "$SECONDS" -lt "$deadline" ]; do
    "$@" && return 0
    sleep 0.25
  done
  return 1
}

# Waits for a server's startup line in its log and prints the port it names; nonzero if it never came.
await_port() { # <log> <regex with the port in group 1>
  local log=$1 pattern=$2 line
  for _ in $(seq 1 40); do
    line=$(grep -m1 -E "$pattern" "$log" 2>/dev/null || true)
    if [[ $line =~ $pattern ]]; then printf '%s\n' "${BASH_REMATCH[1]}"; return 0; fi
    sleep 0.25
  done
  return 1
}

# A header value, or the empty string when the header is absent. A request that fails or never
# answers returns nonzero, so every caller can turn it into a failed check.
header_of() { # <name> [curl args...]
  local name=$1
  shift
  request --fail -o /dev/null -w "%header{$name}" "$@"
}

# A reply asserted on its status and every field its format names. The format must carry
# %{http_code}, so a status is always compared; a 404 or 500 is an answer to assert, not a failure.
expect_reply() { # <label> <expected> <format> [curl args...]
  local label=$1 expected=$2 format=$3 got
  shift 3
  [[ $format == *'%{http_code}'* ]] || fail "expect_reply needs %{http_code} in its format"
  got=$(request -o /dev/null -w "$format" "$@") || fail "$label did not answer"
  [ "$got" = "$expected" ] || fail "$label answered '$got', not '$expected'"
}

expect_header() { # <label> <name> <expected> [curl args...]
  local label=$1 name=$2 expected=$3 value
  shift 3
  value=$(header_of "$name" "$@") || fail "$label did not answer"
  [ "$value" = "$expected" ] || fail "$label sent $name '$value', not '$expected'"
}

expect_header_has() { # <label> <name> <word> [curl args...]
  local label=$1 name=$2 word=$3 value
  shift 3
  value=$(header_of "$name" "$@") || fail "$label did not answer"
  case $value in
    *"$word"*) ;;
    *) fail "$label sent $name '$value', which does not name $word" ;;
  esac
}

set_cookie_of() { # [curl args...]; prints Set-Cookie lines, nonzero when the request fails
  local headers
  headers=$(request --fail -o /dev/null -D - "$@") || return 1
  printf '%s\n' "$headers" | tr -d '\r' | grep -i '^set-cookie:' || true
}

# The language cookie is a session preference written only by a pick: a page view must never set it.
# A request that does not answer fails the run, so an absent header is never mistaken for silence.
expect_cookie_rules() { # <base> [curl args...]
  local base=$1 cookies lang
  shift
  for lang in en ru es; do
    cookies=$(set_cookie_of "$@" "$base/$lang/") || fail "$base/$lang/ did not answer"
    [ -z "$cookies" ] || fail "$base/$lang/ set a cookie on a plain visit"
  done
  cookies=$(set_cookie_of "$@" "$base/") || fail "$base/ did not answer"
  [ -z "$cookies" ] || fail "$base/ set a cookie on a plain visit"
  expect_pick "$base" ru "$@"
}

# A pick redirects to the language address without caching and writes the whole session cookie — the
# four attributes, no expiry, and nothing else. <address> is a language or a language/page path with no
# leading slash; the pick's language is its first segment.
expect_pick() { # <base> <address> [curl args...]
  local base=$1 address=$2 lang cookie
  shift 2
  lang=${address%%/*}
  expect_reply "a pick on /$address/" "302 $base/$address/ no-store" \
    '%{http_code} %{redirect_url} %header{cache-control}' "$@" "$base/$address/?lang=$lang"
  cookie=$(set_cookie_of "$@" "$base/$address/?lang=$lang") || fail "a pick on /$address/ did not answer"
  [ "${cookie#*: }" = "lang-choice=$lang; Path=/; Secure; HttpOnly; SameSite=Lax" ] ||
    fail "a pick on /$address/ wrote '$cookie', not the session cookie with Path=/, Secure, HttpOnly and SameSite=Lax"
}

# A ?lang=<marker> naming a language other than the address's own is not a pick: the page keeps the
# address's language and no cookie is written. <marker> is both the ?lang= value and the stored pick;
# the page's language is the address's first segment. The stored pick is sent on both requests even
# though it is only ever read at the root, so neither a language address nor a capability page can
# let it win.
expect_mismatched_marker() { # <base> <address> <marker> [curl args...]
  local base=$1 address=$2 marker=$3 lang body cookies
  shift 3
  lang=${address%%/*}
  body=$(request --fail "$@" -H "Cookie: lang-choice=$marker" "$base/$address/?lang=$marker") ||
    fail "/$address/ with a mismatched marker did not answer"
  case $body in
    *"<html lang=\"$lang\""*) ;;
    *) fail "a mismatched marker left /$address/" ;;
  esac
  cookies=$(set_cookie_of "$@" -H "Cookie: lang-choice=$marker" "$base/$address/?lang=$marker") ||
    fail "a mismatched marker on /$address/ did not answer"
  [ -z "$cookies" ] || fail "a mismatched marker on /$address/ wrote a cookie"
}

# A response snapshot for confirmation: the status and body size, then the five headers describing the
# body, separated by | and closed by "end" so an absent last header stays a field of its own.
snapshot() { # [curl args...]
  local format='%{http_code} %{size_download}|%header{etag}|%header{vary}'
  format+='|%header{cache-control}|%header{content-language}|%header{content-encoding}|end'
  request --fail -o /dev/null -w "$format" "$@"
}

# A matching validator is confirmed with an empty 304 that repeats everything describing the body: one
# unconditional snapshot reads the validator beside the four other headers it describes, and one
# conditional snapshot repeats them. The page's release version arrives on its own schedule, so a page
# that changed between the two snapshots is read again rather than failed — a deploy must not go red
# because the site did the right thing.
expect_confirmation() { # <label> [curl args...]
  local label=$1 reason i before after before_fields after_fields
  local headers=(etag vary cache-control content-language content-encoding)
  shift
  for _ in 1 2 3 4; do
    before=$(snapshot "$@") || fail "$label did not answer"
    IFS='|' read -r -a before_fields <<<"$before"
    [ "${#before_fields[@]}" = 7 ] || fail "$label sent an incomplete response"
    case ${before_fields[0]} in
      200\ [1-9]*) ;;
      *) fail "$label answered '${before_fields[0]}', not 200 with a body" ;;
    esac
    for i in 0 1 2 3 4; do
      [ -n "${before_fields[$((i + 1))]}" ] || fail "$label sent no ${headers[$i]}"
    done
    after=$(snapshot "$@" -H "If-None-Match: ${before_fields[1]}") || fail "$label did not answer"
    IFS='|' read -r -a after_fields <<<"$after"
    if [ "${after_fields[0]}" != "304 0" ]; then
      reason="answered '${after_fields[0]}' to its own validator, not 304 with no body"
      continue
    fi
    reason=""
    for i in 0 1 2 3 4; do
      if [ "${after_fields[$((i + 1))]}" != "${before_fields[$((i + 1))]}" ]; then
        reason="changed ${headers[$i]} from '${before_fields[$((i + 1))]}' to '${after_fields[$((i + 1))]}' on the 304"
        break
      fi
    done
    if [ -z "$reason" ]; then return 0; fi
  done
  fail "$label $reason"
}

# The served icons: each name maps to the vendored file it is served from. The multi-size ICO answers
# at the browser's default /favicon.ico from the product's mb-icon.ico; the PNGs keep their names.
icon_manifest=(
  "favicon.ico:mb-icon.ico"
  "favicon-32.png:favicon-32.png"
  "apple-touch-icon.png:apple-touch-icon.png"
)

# Each icon is a separate file, not part of the page: it answers with its own type, is never sniffed,
# is served as stored even when a client offers an encoding, is cacheable for a day, and is the
# vendored file byte for byte.
expect_icons() { # <base> <dir> [curl args...]
  local base=$1 dir=$2 pair served asset type url got out
  shift 2
  for pair in "${icon_manifest[@]}"; do
    served=${pair%%:*} asset=${pair#*:}
    case $served in
      *.ico) type=image/vnd.microsoft.icon ;;
      *.png) type=image/png ;;
      *) fail "icon_manifest has no content type for $served" ;;
    esac
    url="$base/$served" got="$dir/$served"
    out=$(request -o "$got" -w '%{http_code} %{content_type} [%header{content-encoding}] %header{cache-control} %header{x-content-type-options}' \
      "$@" -H 'Accept-Encoding: br' "$url") || fail "/$served did not answer"
    [ "$out" = "200 $type [] public, max-age=86400 nosniff" ] ||
      fail "/$served answered '$out', not '200 $type [] public, max-age=86400 nosniff'"
    cmp -s "$got" "$guard_root/assets/$asset" || fail "/$served is not assets/$asset"
  done
}

# A PNG of the expected shape: the dimensions are the width and height words inside the IHDR chunk,
# and the colour type is 2 for truecolour without alpha, 6 with it. The tab icon keeps its alpha; the
# Apple touch icon is flattened.
expect_png() { # <label> <file> <size> <colour type>
  local label=$1 file=$2 size=$3 color=$4 actual
  actual=$(od -An -tu1 -j16 -N8 "$file" |
    awk 'NF { printf "%dx%d\n", $1*16777216+$2*65536+$3*256+$4, $5*16777216+$6*65536+$7*256+$8; exit }')
  [ "$actual" = "$size" ] || fail "$label is $actual, not $size"
  actual=$(od -An -tu1 -j25 -N1 "$file" | awk 'NF { print $1; exit }')
  [ "$actual" = "$color" ] || fail "$label has PNG colour type $actual, not $color"
}

# The page itself is one request: the styles and the site's one script travel inside it, and the
# canonical names its own address. The icons are separate files the browser fetches for its own
# chrome. The landing pages carry the script, inlined; the capability pages carry none. Any other
# script, a content image, a font or an embed would each be another request, so none is allowed.
expect_self_contained() { # <label> <body> [<canonical path>, default /en/] [<scripts>, default 1]
  local label=$1 body=$2 path=${3:-/en/} scripts=${4:-1}
  local external='<(img|iframe|video|audio|picture|source|embed|object)\b|srcset|@font-face|@import|rel="preload"|fonts\.(googleapis|gstatic)'
  case $body in *'<style>'*) ;; *) fail "$label does not inline its styles" ;; esac
  case $body in
    *"<link rel=\"canonical\" href=\"$path\">"*) ;;
    *) fail "$label does not name $path as a root-relative canonical" ;;
  esac
  case $body in *'<link rel="stylesheet"'*) fail "$label still requests a stylesheet" ;; esac
  if grep -qiE "$external" <<<"$body"; then
    fail "$label carries an image, a font or an embed"
  fi
  # Nothing in the markup may act on its own: no handler attribute, no javascript: URL. A tag is
  # flattened first, because an attribute may follow a newline or a slash as well as a space.
  if tr '\n' ' ' <<<"$body" | grep -qiE '<[^>]+[[:space:]/]on[a-z]+[[:space:]]*='; then
    fail "$label carries an inline event handler"
  fi
  if grep -qi 'javascript:' <<<"$body"; then
    fail "$label carries a javascript: URL"
  fi
  expect_copy_script "$label" "$body" "$scripts"
}

# The site's one script, byte for byte: src/copy.js is its only source, and src/site.ts inlines it
# into the landing pages. A second script, a script carrying a source or any other script fails here.
expect_copy_script() { # <label> <body> <expected count>
  local label=$1 body=$2 expected=$3 count got want attribute
  count=$(grep -oi '<script' <<<"$body" | wc -l | tr -d ' ' || true)
  [ "$count" -eq "$expected" ] || fail "$label carries the wrong number of scripts: $count, not $expected"
  [ "$count" -gt 0 ] || return 0
  case $body in
    *'<script>'*'</script>'*) ;;
    *) fail "$label's script is not one plain inline <script> element" ;;
  esac
  # The script takes its words from the page: without them it renders no control.
  for attribute in data-copy-label data-copy-done data-copy-error; do
    case $body in *"$attribute=\""*) ;; *) fail "$label carries no $attribute" ;; esac
  done
  got=$(printf '%s\n' "$body" | sed -n '/<script>/,/<\/script>/p' | sed -e '1s/^.*<script>//' -e '$s/<\/script>.*$//')
  want=$(<"$guard_root/src/copy.js")
  [ -n "$want" ] || fail "src/copy.js is empty"
  [ "$got" = "$want" ] || fail "$label carries a script that is not src/copy.js"
}

# One declared tab icon and one Apple touch icon, both root-absolute. The multi-size ICO answers at the
# browser's default address but is not declared: it is heavy, and the small PNG is the tab icon.
expect_icons_declared() { # <label> <body>
  case $2 in
    *'<link rel="icon" href="/favicon-32.png" type="image/png" sizes="32x32">'*) ;;
    *) fail "$1 does not declare the 32x32 tab icon" ;;
  esac
  case $2 in
    *'<link rel="apple-touch-icon" href="/apple-touch-icon.png">'*) ;;
    *) fail "$1 does not declare the Apple touch icon" ;;
  esac
  case $2 in
    *'<link rel="icon" href="/favicon.ico"'*) fail "$1 declares the heavy ICO as its tab icon" ;;
  esac
}

# A landing page in one language: it carries that language, is self-contained with its one script, and
# declares its icons.
expect_landing_page() { # <base> <lang> [curl args...]
  local base=$1 lang=$2 body
  shift 2
  body=$(request --fail "$@" "$base/$lang/") || fail "$base/$lang/ did not answer"
  case $body in *"<html lang=\"$lang\""*) ;; *) fail "$base/$lang/ did not carry lang=$lang" ;; esac
  expect_self_contained "$base/$lang/" "$body" "/$lang/"
  expect_icons_declared "$base/$lang/" "$body"
}

# The entry picks the language by precedence: the stored pick, then the browser's preferences, then
# English. The language is asserted on the served page, never by following a redirect.
expect_entry_lang() { # <base> <lang> <label> [curl args...]
  local base=$1 lang=$2 label=$3 page
  shift 3
  page=$(request --fail "$@" "$base/") || fail "the entry did not answer for $label"
  case $page in
    *"<html lang=\"$lang\""*) ;;
    *) fail "the entry did not serve $lang for $label" ;;
  esac
}

# A capability page makes the same promises as a landing page and one of its own: it does not depend on
# the visitor, so it varies by encoding alone and is cacheable like the language pages. The unslashed
# form answers without redirecting, the page travels compressed, and its validator is confirmable.
expect_capability_page() { # <base> <language/slug> [curl args...]
  local base=$1 address=$2 lang body location
  shift 2
  lang=${address%%/*}
  body=$(request --fail "$@" "$base/$address/") || fail "/$address/ did not answer"
  case $body in *"<html lang=\"$lang\""*) ;; *) fail "/$address/ did not carry lang=$lang" ;; esac
  expect_self_contained "/$address/" "$body" "/$address/" 0
  expect_icons_declared "/$address/" "$body"
  location=$(header_of location "$@" "$base/$address") || fail "/$address did not answer"
  [ -z "$location" ] || fail "/$address redirected to '$location'; both forms must answer the page"
  expect_reply "/$address/ with br" '200 [br] Accept-Encoding private, max-age=60, must-revalidate' \
    '%{http_code} [%header{content-encoding}] %header{vary} %header{cache-control}' \
    "$@" -H 'Accept-Encoding: br' "$base/$address/"
  expect_reply "/$address/ without an encoding" '200 [] Accept-Encoding private, max-age=60, must-revalidate' \
    '%{http_code} [%header{content-encoding}] %header{vary} %header{cache-control}' \
    "$@" "$base/$address/"
  expect_confirmation "/$address/" "$@" -H 'Accept-Encoding: br' "$base/$address/"
}
