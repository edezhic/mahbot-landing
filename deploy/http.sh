# Shared HTTP assertion helpers, sourced by deploy/smoke.sh, deploy/verify.sh and deploy/dist.sh.
# Each sourcing script defines its own fail(), which the helpers call, resolved at call time.

# The repository this file belongs to: the script guard compares a page with its one source.
guard_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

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
# The validator is read for itself, immediately before the conditional request: the page's release
# version arrives on its own schedule, so a page that changed between two requests of this check is
# read again rather than failed — a deploy must not go red because the site did the right thing.
expect_confirmation() { # <label> [curl args...]
  local label=$1 attempt etag status header before after reason
  shift
  for attempt in 1 2 3 4; do
    etag=$(header_of etag "$@") || fail "$label did not answer"
    [ -n "$etag" ] || fail "$label sent no ETag"
    status=$(request --fail -o /dev/null -w '%{http_code} %{size_download}' "$@" -H "If-None-Match: $etag") ||
      fail "$label did not answer"
    if [ "$status" != "304 0" ]; then
      reason="answered '$status' to its own validator, not 304 with no body"
      continue
    fi
    reason=""
    for header in etag vary cache-control content-language content-encoding; do
      before=$(header_of "$header" "$@") || fail "$label did not answer"
      after=$(header_of "$header" "$@" -H "If-None-Match: $etag") || fail "$label did not answer"
      [ -n "$before" ] || fail "$label sent no $header"
      if [ "$after" != "$before" ]; then
        reason="changed $header from '$before' to '$after' on the 304"
        break
      fi
    done
    if [ -z "$reason" ]; then return 0; fi
  done
  fail "$label $reason"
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

# The page itself is one request: the styles and the site's one script travel inside it, and the
# canonical names its own address. The icons are separate files the browser fetches for its own
# chrome. The landing pages carry the script, inlined; the capability pages carry none. Any other
# script, a content image, a font or an embed would each be another request, so none is allowed.
expect_self_contained() { # <label> <body> [<canonical path>, default /en/] [<scripts>, default 1]
  local label=$1 body=$2 path=${3:-/en/} scripts=${4:-1}
  # A content image, a font or an embed would each be another request.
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

# The byte offset of the first occurrence of a string in a page, or nothing when it is absent. The
# caller fails on an empty answer, so an absent marker can never pass an order comparison.
offset_of() { # <body> <string>
  grep -Fbo -- "$2" <<<"$1" | sed -n '1s/:.*//p' || true
}

# The landing page's "How it works" section: its heading and both paragraphs are the owner's wording,
# asserted verbatim, and its place is between the install block and "What it is". The drawings are
# vector, drawn in the page: two inline SVGs, hidden from assistive technology and carrying no words.
expect_how_section() { # <label> <body> <lang>
  local label=$1 body=$2 lang=$3
  local heading p1 p2 get_at how_at what_at section h_at art1 p1_at art2 p2_at drawings
  case $lang in
    en)
      heading='How it works'
      p1='One agent is the whole conversation. You say what you need; it works out what has to happen and gets it done — itself, or through the agents that fit.'
      p2='Other people can be brought in. Each gets their own agent, with the capabilities you give them.'
      ;;
    ru)
      heading='Как это работает'
      p1='Один агент — весь разговор. Вы говорите, что нужно; он решает, что для этого сделать, и доводит дело до конца — сам или через тех агентов, что подходят.'
      p2='Других людей можно подключить. У каждого будет свой агент — с теми возможностями, которые вы ему дадите.'
      ;;
    es)
      heading='Cómo funciona'
      p1='Un solo agente es toda la conversación. Tú dices lo que necesitas; él decide qué hay que hacer y lo lleva a término — él mismo o con los agentes que encajen.'
      p2='Puedes sumar a otras personas. Cada una recibe su propio agente, con las capacidades que le des.'
      ;;
    *) fail "$label: unknown language '$lang'" ;;
  esac

  get_at=$(offset_of "$body" '<section class="section" id="get">')
  how_at=$(offset_of "$body" '<section class="section" id="how">')
  what_at=$(offset_of "$body" '<section class="section" id="what">')
  [ -n "$get_at" ] || fail "$label does not carry the install block"
  [ -n "$how_at" ] || fail "$label does not carry the how section"
  [ -n "$what_at" ] || fail "$label does not carry What it is"
  [ "$get_at" -lt "$how_at" ] && [ "$how_at" -lt "$what_at" ] ||
    fail "$label does not place the how section between the install block and What it is"

  section=$(tail -c +"$((how_at + 1))" <<<"$body" | head -c "$((what_at - how_at))")
  h_at=$(offset_of "$section" "<h2>$heading</h2>")
  art1=$(offset_of "$section" '<svg class="flow-art')
  p1_at=$(offset_of "$section" "<p>$p1</p>")
  art2=$(offset_of "$section" '<svg class="flow-art flow-quiet"')
  p2_at=$(offset_of "$section" "<p>$p2</p>")
  [ -n "$h_at" ] || fail "$label does not carry the how section's heading"
  [ -n "$art1" ] || fail "$label does not carry the first drawing"
  [ -n "$p1_at" ] || fail "$label does not carry the how section's first paragraph"
  [ -n "$art2" ] || fail "$label does not carry the second drawing"
  [ -n "$p2_at" ] || fail "$label does not carry the how section's second paragraph"
  [ "$h_at" -lt "$art1" ] && [ "$art1" -lt "$p1_at" ] && [ "$p1_at" -lt "$art2" ] && [ "$art2" -lt "$p2_at" ] ||
    fail "$label does not carry the heading, the first drawing and paragraph, then the second drawing and paragraph, in order"

  drawings=$(grep -Eo '<svg class="flow-art[^>]*aria-hidden="true"' <<<"$section" | wc -l | tr -d ' ') || true
  [ "$drawings" = 2 ] || fail "$label does not carry both drawings as decorative inline SVG"
  case $section in
    *'<text'* | *'<title'* | *'<desc'* | *'<image'* | *'<foreignObject'*)
      fail "$label's drawings carry words, an image or a reference" ;;
  esac
}

# A capability page makes the same promises as a landing page and one of its own: it does not depend on
# the visitor, so it varies by encoding alone and is cacheable like the language pages. Both forms of
# the address answer the page itself, it travels compressed, and its validator is confirmable.
expect_capability_page() { # <base> <language/slug> [curl args...]
  local base=$1 address=$2 lang=${2%%/*} body location
  shift 2
  body=$(request --fail "$@" "$base/$address/") || fail "/$address/ did not answer"
  case $body in *"<html lang=\"$lang\""*) ;; *) fail "/$address/ did not carry lang=$lang" ;; esac
  case $body in *'id="how"'*) fail "/$address/ carries the landing page's how section" ;; esac
  expect_self_contained "/$address/" "$body" "/$address/" 0
  expect_icons_declared "/$address/" "$body"
  location=$(header_of location "$@" "$base/$address") || fail "/$address did not answer"
  [ -z "$location" ] || fail "/$address redirected to '$location'; both forms must answer the page"
  expect_header "/$address/" content-encoding br "$@" -H 'Accept-Encoding: br' "$base/$address/"
  expect_header "/$address/" vary 'Accept-Encoding' "$@" "$base/$address/"
  expect_header "/$address/" cache-control 'private, max-age=60, must-revalidate' "$@" "$base/$address/"
  expect_confirmation "/$address/" "$@" -H 'Accept-Encoding: br' "$base/$address/"
}
