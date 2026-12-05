#!/usr/bin/env bash
# Runs on the deploy host.
#   install <release> <domain> <artifact> <checksum>
#   rollback <release> <live>
#   acme-log
# Progress goes to stderr; the KEY=VALUE lines on stdout are read by the workflow.
set -euo pipefail

APP_DIR=/opt/mahbot-landing
RELEASES=$APP_DIR/releases
SERVICE=mahbot-landing
SERVICE_USER=mahbot-landing
ENV_FILE=/etc/mahbot-landing.env
CADDYFILE=/etc/caddy/Caddyfile
DEFAULT_PORT=8794
MEMORY_MAX=256M
CERT_WAIT=90

action=${1:?usage: remote.sh install|rollback|acme-log}
release=${2:-}
live=""
switched=0
staging=""
unit=""
caddy_tmp=""

log() { printf '%s\n' "$*" >&2; }
emit() { printf '%s=%s\n' "$1" "$2"; }

effective_port() {
  local port=""
  if [ -f "$ENV_FILE" ]; then
    port=$(sed -n 's/^PORT=\([0-9][0-9]*\).*/\1/p' "$ENV_FILE" | tail -n 1)
  fi
  printf '%s\n' "${port:-$DEFAULT_PORT}"
}

# The app answers only on loopback; this is the pre-flight check before the proxy is pointed at it.
# It reads the status code alone.
app_answers() {
  local port=$1 attempt body
  for attempt in $(seq 1 30); do
    body=$(timeout 5 bash -c "
      exec 3<>/dev/tcp/127.0.0.1/$port || exit 1
      printf 'GET /en/ HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n' >&3
      cat <&3
    " 2>/dev/null) || body=""
    case ${body%%$'\r\n'*} in *" 200 "*) return 0 ;; esac
    sleep 1
  done
  return 1
}

# The commit of the release that is serving now, or `none` when nothing is installed.
# Anything else is unreadable, and the caller must fail rather than read it as a first install.
live_release() {
  local target
  if [ ! -L "$APP_DIR/current" ] && [ ! -e "$APP_DIR/current" ]; then
    printf 'none\n'
    return 0
  fi
  [ -L "$APP_DIR/current" ] || return 1
  target=$(readlink -f "$APP_DIR/current") || return 1
  [ -d "$target" ] || return 1
  case $target in "$RELEASES"/*) ;; *) return 1 ;; esac
  target=${target##*/}
  [[ "$target" =~ ^[0-9a-f]{40}$ ]] || return 1
  printf '%s\n' "$target"
}

# True when the proxy holds certificates that verify for both names it serves. The site is HTTPS
# only, so a deploy without them fails instead of falling back to plain HTTP.
cert_ready() { # <domain>
  local host domain=${1:?cert_ready needs the apex name it is checking}
  for host in "$domain" "www.$domain"; do
    timeout 5 openssl s_client -connect 127.0.0.1:443 -servername "$host" \
      -verify_hostname "$host" -verify_return_error </dev/null >/dev/null 2>&1 || return 1
  done
}

write_unit() {
  cat <<UNIT
[Unit]
Description=MahBot landing page
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=$SERVICE_USER
Group=$SERVICE_USER
WorkingDirectory=$APP_DIR
EnvironmentFile=-$ENV_FILE
Environment=HOME=/var/lib/$SERVICE
ExecStart=$APP_DIR/current/mahbot-landing
Restart=always
RestartSec=2
MemoryMax=$MEMORY_MAX
TasksMax=64
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
PrivateTmp=true
StateDirectory=$SERVICE
UMask=0022

[Install]
WantedBy=multi-user.target
UNIT
}

# The site is HTTPS only: every HTTP request is answered with a permanent redirect to the same path
# and query on the encrypted apex, and www lands there too. Nothing is ever served over plain HTTP.
# HSTS is never sent on a plain answer: it would pin a name that never proved it can serve TLS.
# The site compresses and validates its own responses, so the proxy adds no encoding: re-encoding a
# body here would pair it with a validator that describes a different one.
write_caddyfile() { # <domain> <port>
  local domain=${1:?write_caddyfile needs the apex name} port=${2:?write_caddyfile needs the port}
  cat <<CADDY
{
	auto_https disable_redirects
}

http://$domain, http://www.$domain {
	redir https://$domain{uri} permanent
}

https://$domain, https://www.$domain {
	@www host www.$domain
	# Six months, no includeSubDomains, no preload. The proxy owns it because it answers requests the
	# site never sees: the www redirect below and the plain-HTTP redirect above.
	header Strict-Transport-Security "max-age=15552000"
	redir @www https://$domain{uri} permanent
	reverse_proxy 127.0.0.1:$port {
		# The site negotiates and produces its own encoding, and validates each one. Left on, the
		# transport would ask for gzip itself and decompress the answer, pairing an unencoded body
		# with an encoded validator.
		transport http {
			compression off
		}
	}
}
CADDY
}

# The proxy is only repointed at a configuration the installed caddy has accepted.
apply_caddy() { # <domain> <port>
  local domain=${1:?apply_caddy needs the apex name} port=${2:?apply_caddy needs the port}
  caddy_tmp=$(mktemp "/etc/caddy/.Caddyfile.XXXXXX")
  write_caddyfile "$domain" "$port" > "$caddy_tmp"
  caddy validate --config "$caddy_tmp" --adapter caddyfile >/dev/null
  chmod 644 "$caddy_tmp"
  mv -f "$caddy_tmp" "$CADDYFILE"
  caddy_tmp=""
  systemctl enable caddy >/dev/null
  systemctl reload-or-restart caddy
}

# Keeps the release that is current and the one that was serving before this run: enough to
# roll back, nothing to accumulate.
prune() {
  local live=$1 keep=() link dir kept
  for link in "$APP_DIR/current" "$RELEASES/$live"; do
    if [ -e "$link" ]; then keep+=("$(readlink -f "$link")"); fi
  done
  for dir in "$RELEASES"/*; do
    [ -d "$dir" ] || continue
    dir=$(readlink -f "$dir")
    kept=0
    for link in "${keep[@]}"; do
      if [ "$dir" = "$link" ]; then kept=1; fi
    done
    if [ "$kept" -eq 0 ]; then rm -rf "$dir"; fi
  done
}

# Puts back the release that was serving before the run, never an older one, and undoes a first
# install. `live` comes from the run that is asking, so no state file is read back.
rollback_site() {
  local target port current mode
  target=$RELEASES/$release
  port=$(effective_port)

  if [ "$live" = none ]; then
    # Nothing was serving before the run: leave no half-configured service behind. The proxy keeps
    # its configuration and its certificate storage, so a retry re-attempts issuance from a working
    # state instead of a blank one.
    log "nothing was serving before the run: disabling the service and removing the release"
    systemctl disable --now "$SERVICE" >/dev/null 2>&1 || true
    rm -f "$APP_DIR/current" "$APP_DIR/current.tmp"
    rm -rf "$target"
    emit ROLLBACK torn-down
    emit CURRENT none
    return 0
  fi

  if [ "$live" = "$release" ]; then
    # This run reinstalled the release that was already serving: keep it, and put back the binary
    # it replaced if the new one never answered.
    if [ -f "$target/.mahbot-landing.old" ]; then
      mv -f "$target/.mahbot-landing.old" "$target/mahbot-landing" ||
        log "could not put back the binary that was serving before the run"
    fi
    if systemctl restart "$SERVICE" && app_answers "$port"; then
      log "kept $live, the release that was serving before the run"
      emit ROLLBACK kept
      emit CURRENT "$live"
      return 0
    fi
    log "$live, the release that was serving before the run, did not answer on 127.0.0.1:$port"
    emit ROLLBACK failed
    emit CURRENT "$live"
    return 1
  fi

  if [ ! -d "$RELEASES/$live" ]; then
    log "the release that was serving before the run ($live) is gone; the site may be down"
    emit ROLLBACK failed
    emit CURRENT "$(live_release 2>/dev/null || printf 'unknown')"
    return 1
  fi

  current=$(live_release 2>/dev/null || true)
  if [ "$current" = "$live" ]; then
    log "$live is already current; nothing to switch"
    mode=kept
  elif ln -sfn "$RELEASES/$live" "$APP_DIR/current.tmp" &&
    mv -T "$APP_DIR/current.tmp" "$APP_DIR/current"; then
    mode=restored
  else
    rm -f "$APP_DIR/current.tmp"
    log "could not switch the current release back to $live"
    emit ROLLBACK failed
    emit CURRENT "$(live_release 2>/dev/null || printf 'unknown')"
    return 1
  fi
  rm -rf "$target"
  if systemctl restart "$SERVICE" && app_answers "$port"; then
    log "$live answers on 127.0.0.1:$port; the rollback is $mode"
    emit ROLLBACK "$mode"
    emit CURRENT "$live"
    return 0
  fi
  log "$live is current but does not answer on 127.0.0.1:$port"
  emit ROLLBACK failed
  emit CURRENT "$live"
  return 1
}

# Removes what a failed or interrupted attempt leaves behind, so staging cannot accumulate: partial
# uploads, temporary links, temp unit and proxy files, releases nothing points at, and the state
# files of the layout before this one. The artifact this run is installing is the one that survives.
sweep() { # <artifact>
  local path artifact=${1:?sweep needs the artifact this run is installing}
  rm -rf "$RELEASES"/.*.part "$APP_DIR/current.tmp" "$APP_DIR/had-live" "$APP_DIR/previous"
  rm -rf /etc/systemd/system/."$SERVICE".* /etc/caddy/.Caddyfile.*
  for path in /root/mahbot-landing-*; do
    [ -e "$path" ] || continue
    if [ "$path" = "$artifact" ]; then continue; fi
    rm -rf "$path"
  done
  prune "$live"
}

install_site() {
  local port target tls deadline

  cleanup() {
    local status=$?
    rm -f "${artifact:-}" "${staging:-}" "${unit:-}" "${caddy_tmp:-}" 2>/dev/null || true
    if [ "$status" -ne 0 ] && [ "$switched" -eq 1 ]; then
      log "install failed after the switch; restoring what was serving"
      rollback_site || true
    fi
    exit "$status"
  }
  trap cleanup EXIT
  trap 'exit 143' TERM
  trap 'exit 130' INT
  trap 'exit 129' HUP

  [[ "$release" =~ ^[0-9a-f]{40}$ ]] || { log "release is not a full commit hash"; exit 2; }
  [[ "$domain" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$ ]] || { log "domain is not a DNS name"; exit 2; }
  [[ "$domain" != www.* ]] || { log "domain must be the apex name, without www"; exit 2; }
  [ -n "$artifact" ] && [ -n "$checksum" ] || { log "artifact and checksum are required"; exit 2; }

  # What is serving now travels with the run: the rollback step is told what to put back instead of
  # reading it back from the machine. An unreadable state must never pass for a first install.
  live=$(live_release) ||
    { log "cannot read the release that is serving; refusing to touch the site"; exit 1; }
  emit LIVE "$live"
  log "the release serving before this run: $live"

  if ! command -v caddy >/dev/null 2>&1; then
    log "installing the proxy"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq --no-install-recommends caddy
  fi

  id -u "$SERVICE_USER" >/dev/null 2>&1 ||
    useradd --system --no-create-home --shell /usr/sbin/nologin "$SERVICE_USER"

  install -d -m 755 "$APP_DIR" "$RELEASES"
  sweep "$artifact"

  if [ ! -f "$ENV_FILE" ]; then
    printf 'PORT=%s\nHOST=127.0.0.1\n' "$DEFAULT_PORT" > "$ENV_FILE"
    chmod 644 "$ENV_FILE"
  fi
  port=$(effective_port)

  # The artifact is checked before it is referenced, so a half-written upload never becomes current.
  staging="$RELEASES/.$release.part"
  install -m 755 -o root -g root "$artifact" "$staging"
  if ! echo "$checksum  $staging" | sha256sum -c --status; then
    log "the uploaded artifact does not match its checksum"
    exit 1
  fi
  target=$RELEASES/$release
  install -d -m 755 "$target"
  # A re-run of the commit that is already serving keeps the binary that works until the new one
  # has answered.
  if [ "$live" = "$release" ] && [ -f "$target/mahbot-landing" ]; then
    mv -f "$target/mahbot-landing" "$target/.mahbot-landing.old"
  fi
  mv -f "$staging" "$target/mahbot-landing"
  staging=""
  switched=1

  ln -sfn "$target" "$APP_DIR/current.tmp"
  # The site is about to be switched: say so, in case the connection dies before the rollback does.
  emit SWITCHED 1
  mv -T "$APP_DIR/current.tmp" "$APP_DIR/current"

  unit=$(mktemp "/etc/systemd/system/.$SERVICE.XXXXXX")
  write_unit > "$unit"
  chmod 644 "$unit"
  mv -f "$unit" "/etc/systemd/system/$SERVICE.service"
  unit=""
  systemctl daemon-reload
  systemctl enable "$SERVICE" >/dev/null
  systemctl restart "$SERVICE"

  if ! app_answers "$port"; then
    log "the service did not answer on 127.0.0.1:$port"
    exit 1
  fi

  # The site is HTTPS only, so a deploy without a certificate fails: the proxy is pointed at the
  # redirecting configuration, which starts issuance, and the run stops when either name lacks one.
  apply_caddy "$domain" "$port"
  log "checking for certificates for $domain and www.$domain, waiting up to ${CERT_WAIT}s"
  tls=missing
  deadline=$((SECONDS + CERT_WAIT))
  while :; do
    if cert_ready "$domain"; then tls=ready; break; fi
    if [ "$SECONDS" -ge "$deadline" ]; then break; fi
    sleep 3
  done
  emit TLS "$tls"
  if [ "$tls" != ready ]; then
    log "no valid certificate for $domain or www.$domain; the site is not live over HTTPS"
    acme_log >&2
    exit 1
  fi

  rm -f "$target/.mahbot-landing.old"
  switched=0
  log "installed $release; the app listens on 127.0.0.1:$port; TLS $tls"
}

acme_log() {
  journalctl -u caddy --no-pager -n 500 2>/dev/null |
    grep -iE 'acme|certificate|obtain|error' | tail -n 5 || true
}

case $action in
  install)
    domain=${3:-}
    artifact=${4:-}
    checksum=${5:-}
    install_site
    ;;
  rollback)
    [[ "$release" =~ ^[0-9a-f]{40}$ ]] || { log "release is not a full commit hash"; exit 2; }
    live=${3:-}
    if [ "$live" != none ] && [[ ! "$live" =~ ^[0-9a-f]{40}$ ]]; then
      log "rollback needs the release that was serving before the run"
      exit 2
    fi
    rollback_site
    ;;
  acme-log) acme_log ;;
  *)
    log "unknown action: $action"
    exit 2
    ;;
esac
