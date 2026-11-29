#!/usr/bin/env bash
# Runs on the deploy host. `install` converges the machine and switches the artifact;
# `rollback` restores the previous artifact, keeps one that was already live, or disables a first install.
set -euo pipefail

APP_DIR=/opt/mahbot-landing
RELEASES=$APP_DIR/releases
SERVICE=mahbot-landing
SERVICE_USER=mahbot-landing
ENV_FILE=/etc/mahbot-landing.env
CADDYFILE=/etc/caddy/Caddyfile
DEFAULT_PORT=8794
MEMORY_MAX=256M

action=${1:?usage: remote.sh install|rollback|acme-log}
release=${2:-}
domain=${3:-}
artifact=${4:-}
checksum=${5:-}
switched=0
had_live=0
staging=""
unit=""
caddy_tmp=""

log() { printf '%s\n' "$*" >&2; }

effective_port() {
  local port=""
  if [ -f "$ENV_FILE" ]; then
    port=$(sed -n 's/^PORT=\([0-9][0-9]*\).*/\1/p' "$ENV_FILE" | tail -n 1)
  fi
  printf '%s\n' "${port:-$DEFAULT_PORT}"
}

# The app answers only on loopback; this is the pre-flight check before the proxy is pointed at it.
app_answers() {
  local port=$1 attempt body
  for attempt in $(seq 1 30); do
    body=$(timeout 5 bash -c "
      exec 3<>/dev/tcp/127.0.0.1/$port || exit 1
      printf 'GET /en/ HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n' >&3
      cat <&3
    " 2>/dev/null) || body=""
    case $body in *" 200 "*MahBot*) return 0 ;; esac
    sleep 1
  done
  return 1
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

# HTTP never redirects to HTTPS: a certificate that is not ready must not break the page.
# www redirects to the apex over the scheme the visitor used.
write_caddyfile() {
  local port=$1
  cat <<CADDY
{
	auto_https disable_redirects
}

http://$domain, http://www.$domain, https://$domain, https://www.$domain {
	@www host www.$domain
	redir @www {scheme}://$domain{uri} permanent
	encode zstd gzip
	reverse_proxy 127.0.0.1:$port {
		transport http {
			keepalive 5s
		}
	}
}
CADDY
}

# Keep exactly the current and the previous release: enough to roll back, nothing to accumulate.
prune() {
  local keep=() link dir kept
  for link in current previous; do
    if [ -L "$APP_DIR/$link" ]; then keep+=("$(readlink -f "$APP_DIR/$link")"); fi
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

rollback_site() {
  local target port failed
  failed=$(readlink -f "${RELEASES:?}/$release" 2>/dev/null || true)
  if [ -f "$APP_DIR/had-live" ]; then had_live=$(cat "$APP_DIR/had-live"); fi

  if [ -L "$APP_DIR/previous" ] && target=$(readlink -f "$APP_DIR/previous") && [ -d "$target" ] && [ "$target" != "$failed" ]; then
    ln -sfn "$target" "$APP_DIR/current.tmp"
    mv -T "$APP_DIR/current.tmp" "$APP_DIR/current"
    rm -f "$APP_DIR/previous"
    systemctl restart "$SERVICE"
    rm -rf "${RELEASES:?}/$release"
    port=$(effective_port)
    if app_answers "$port"; then
      log "rolled back to $target"
      printf 'ROLLBACK=restored\n'
    else
      log "rolled back to $target, but it did not answer on 127.0.0.1:$port"
      printf 'ROLLBACK=failed\n'
      return 1
    fi
    return 0
  fi

  if [ "${had_live:-0}" = 1 ]; then
    # This release was already serving before the run: keep it instead of taking the site down.
    systemctl restart "$SERVICE" || {
      log "no distinct previous release; restarting $release failed"
      printf 'ROLLBACK=failed\n'
      return 1
    }
    log "no distinct previous release; kept $release"
    printf 'ROLLBACK=kept\n'
    return 0
  fi

  # First install: leave no half-configured service and no placeholder proxy site.
  log "no previous artifact: disabling the service and removing the proxy site"
  systemctl disable --now "$SERVICE" >/dev/null 2>&1 || true
  rm -f "$APP_DIR/current" "$APP_DIR/previous" "$APP_DIR/current.tmp"
  rm -rf "${RELEASES:?}/$release"
  if [ -d "$(dirname "$CADDYFILE")" ]; then
    printf '# No site is configured.\n' > "$CADDYFILE"
    systemctl reload-or-restart caddy >/dev/null 2>&1 || true
  fi
  printf 'ROLLBACK=torn-down\n'
}

install_site() {
  local port target current_target

  cleanup() {
    local status=$?
    rm -f "${artifact:-}" "${staging:-}" "${unit:-}" "${caddy_tmp:-}" 2>/dev/null || true
    if [ "$status" -ne 0 ] && [ "$switched" -eq 1 ]; then
      log "install failed after the switch; restoring the previous state"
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

  if ! command -v caddy >/dev/null 2>&1; then
    log "installing the proxy"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq --no-install-recommends caddy
  fi

  id -u "$SERVICE_USER" >/dev/null 2>&1 ||
    useradd --system --no-create-home --shell /usr/sbin/nologin "$SERVICE_USER"

  install -d -m 755 "$APP_DIR" "$RELEASES"
  rm -f "$RELEASES"/.*.part 2>/dev/null || true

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
  install -d -m 755 "$RELEASES/$release"
  mv -f "$staging" "$RELEASES/$release/mahbot-landing"

  had_live=0
  if [ -L "$APP_DIR/current" ] && [ -d "$(readlink -f "$APP_DIR/current")" ]; then had_live=1; fi
  printf '%s\n' "$had_live" > "$APP_DIR/had-live"

  target=$(readlink -f "$RELEASES/$release")
  if [ -L "$APP_DIR/current" ]; then
    current_target=$(readlink -f "$APP_DIR/current")
    if [ "$current_target" != "$target" ]; then
      ln -sfn "$current_target" "$APP_DIR/previous"
    fi
  fi
  ln -sfn "$target" "$APP_DIR/current.tmp"
  mv -T "$APP_DIR/current.tmp" "$APP_DIR/current"
  switched=1

  unit=$(mktemp "/etc/systemd/system/.$SERVICE.XXXXXX")
  write_unit > "$unit"
  chmod 644 "$unit"
  mv -f "$unit" "/etc/systemd/system/$SERVICE.service"
  systemctl daemon-reload
  systemctl enable "$SERVICE" >/dev/null
  systemctl restart "$SERVICE"

  if ! app_answers "$port"; then
    log "the service did not answer on 127.0.0.1:$port"
    exit 1
  fi

  # The proxy is only repointed at a configuration Caddy has accepted.
  caddy_tmp=$(mktemp "/etc/caddy/.Caddyfile.XXXXXX")
  write_caddyfile "$port" > "$caddy_tmp"
  caddy validate --config "$caddy_tmp" --adapter caddyfile >/dev/null
  chmod 644 "$caddy_tmp"
  mv -f "$caddy_tmp" "$CADDYFILE"
  systemctl enable caddy >/dev/null
  systemctl reload-or-restart caddy

  prune
  switched=0
  log "installed $release; the app listens on 127.0.0.1:$port"
}

acme_log() {
  journalctl -u caddy --no-pager -n 500 2>/dev/null |
    grep -iE 'acme|certificate|obtain|error' | tail -n 5 || true
}

case $action in
  install) install_site ;;
  rollback)
    [[ "$release" =~ ^[0-9a-f]{40}$ ]] || { log "release is not a full commit hash"; exit 2; }
    rollback_site
    ;;
  acme-log) acme_log ;;
  *)
    log "unknown action: $action"
    exit 2
    ;;
esac
