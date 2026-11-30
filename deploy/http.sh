# Shared HTTP assertion helpers, sourced by deploy/smoke.sh and deploy/verify.sh.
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

# One request: the styles travel inside the page, and the canonical names its language address.
expect_self_contained() { # <label> <body> [<lang>, default en]
  local label=$1 body=$2 lang=${3:-en}
  case $body in *'<style>'*) ;; *) fail "$label does not inline its styles" ;; esac
  case $body in
    *"<link rel=\"canonical\" href=\"/$lang/\">"*) ;;
    *) fail "$label does not name /$lang/ as a root-relative canonical" ;;
  esac
  case $body in *'<link rel="stylesheet"'*) fail "$label still requests a stylesheet" ;; esac
}
