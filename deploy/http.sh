# Shared HTTP assertion helpers, sourced by deploy/smoke.sh, deploy/verify.sh and deploy/dist.sh.
# Each sourcing script defines its own fail(), which the helpers call, resolved at call time.

request() { curl --silent --show-error --max-time 30 "$@"; }

# A header value, or the empty string when the header is absent. A request that never answered
# returns nonzero, so every caller can turn silence into a failed check.
header_of() { # <name> [curl args...]
  local name=$1
  shift
  request --fail -o /dev/null -w "%header{$name}" "$@"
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

# A matching validator is confirmed with an empty 304 that repeats everything describing the body.
# The comparison is per header: each must be present on the 200 and unchanged on the 304.
expect_confirmation() { # <label> <etag> [curl args...]
  local label=$1 etag=$2 status header before after
  shift 2
  status=$(request --fail -o /dev/null -w '%{http_code} %{size_download}' "$@" -H "If-None-Match: $etag") ||
    fail "$label did not answer"
  [ "$status" = "304 0" ] || fail "$label answered '$status', not 304 with no body"
  for header in etag vary cache-control content-language content-encoding; do
    before=$(header_of "$header" "$@") || fail "$label did not answer"
    after=$(header_of "$header" "$@" -H "If-None-Match: $etag") || fail "$label did not answer"
    [ -n "$before" ] || fail "$label sent no $header"
    [ "$after" = "$before" ] || fail "the 304 changed $header from '$before' to '$after'"
  done
}

# An icon is a separate file, not part of the page: it answers with its own type, is never sniffed,
# and is cacheable for a day so a repeat visit does not fetch it again.
expect_icon() { # <label> <url> <content type> [curl args...]
  local label=$1 url=$2 type=$3 out
  shift 3
  out=$(request -o /dev/null -w '%{http_code} %{content_type}' "$@" "$url") || fail "$label did not answer"
  [ "$out" = "200 $type" ] || fail "$label answered '$out', not 200 $type"
  # An icon is served as stored, even when the client offers an encoding.
  expect_header "$label" content-encoding '' "$@" -H 'Accept-Encoding: br' "$url"
  expect_header "$label" cache-control 'public, max-age=86400' "$@" "$url"
  expect_header "$label" x-content-type-options nosniff "$@" "$url"
}

# The icon the server answers is the vendored file, byte for byte.
expect_icon_file() { # <label> <url> <destination> <expected file> [curl args...]
  local label=$1 url=$2 got=$3 expected=$4
  shift 4
  request --fail -o "$got" "$@" "$url" || fail "$label did not answer"
  cmp -s "$got" "$expected" || fail "$label is not $expected"
}

# PNG dimensions live in the IHDR: width and height are the two big-endian words after it.
png_size() { # <file>
  od -An -tu1 -j16 -N8 "$1" |
    awk 'NF { printf "%dx%d\n", $1*16777216+$2*65536+$3*256+$4, $5*16777216+$6*65536+$7*256+$8; exit }'
}

# PNG colour type: 2 is truecolour without alpha, 6 is truecolour with alpha.
png_color_type() { # <file>
  od -An -tu1 -j25 -N1 "$1" | awk 'NF { print $1; exit }'
}

# A PNG of the expected shape: the tab icon keeps its alpha, the Apple touch icon is flattened.
expect_png() { # <label> <file> <size> <colour type>
  local label=$1 file=$2 size=$3 color=$4 actual
  actual=$(png_size "$file")
  [ "$actual" = "$size" ] || fail "$label is $actual, not $size"
  actual=$(png_color_type "$file")
  [ "$actual" = "$color" ] || fail "$label has PNG colour type $actual, not $color"
}

# The page itself is one request: the styles travel inside it, and the canonical names its language
# address. The icons are separate files the browser fetches for its own chrome.
expect_self_contained() { # <label> <body> [<lang>, default en]
  local label=$1 body=$2 lang=${3:-en}
  case $body in *'<style>'*) ;; *) fail "$label does not inline its styles" ;; esac
  case $body in
    *"<link rel=\"canonical\" href=\"/$lang/\">"*) ;;
    *) fail "$label does not name /$lang/ as a root-relative canonical" ;;
  esac
  case $body in *'<link rel="stylesheet"'*) fail "$label still requests a stylesheet" ;; esac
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
