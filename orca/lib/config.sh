# shellcheck shell=bash
# Config files, systemd drop-in/update units, and network detection.
# ---------------------------------------------------------------------------
# Config and state
# ---------------------------------------------------------------------------

load_config() {
  if [ -f "$INSTALL_CONF" ]; then
    # The file is created by this tool and is user-owned. Source it so paths
    # and values behave exactly as written.
    # shellcheck disable=SC1090
    source "$INSTALL_CONF"
    # Follow an install root changed in install.conf.
    if [ -n "${ORCA_INSTALL_DIR:-}" ]; then
      OPT_DIR="$ORCA_INSTALL_DIR"
    fi
  fi
}

write_install_conf() {
  if [ "$DRY_RUN" -eq 0 ]; then
    mkdir -p "$CONFIG_DIR"
    chmod 700 "$CONFIG_DIR" 2>/dev/null || true
  fi
  render_template "$TEMPLATE_DIR/install.conf" "$INSTALL_CONF" 600 \
    "CHANNEL=$(printf '%q' "$ORCA_CHANNEL")" \
    "INSTALL_DIR=$(printf '%q' "$OPT_DIR")" \
    "PORT=$(printf '%q' "$ORCA_PORT")" \
    "NET_MODE=$(printf '%q' "$ORCA_NET_MODE")" \
    "ADDRESS_LAN=$(printf '%q' "$ORCA_ADDRESS_LAN")" \
    "ADDRESS_TAILSCALE=$(printf '%q' "$ORCA_ADDRESS_TAILSCALE")" \
    "ADDRESS_MANUAL=$(printf '%q' "$ORCA_ADDRESS_MANUAL")" \
    "PAIRING_ADDRESS=$(printf '%q' "$ORCA_PAIRING_ADDRESS")" \
    "BIND_ADDRESS=$(printf '%q' "$ORCA_BIND_ADDRESS")" \
    "AUTO_UPDATE=$(printf '%q' "$ORCA_AUTO_UPDATE")" \
    "UPDATE_INTERVAL=$(printf '%q' "$ORCA_UPDATE_INTERVAL")" \
    "UPDATE_WINDOW=$(printf '%q' "$ORCA_UPDATE_WINDOW")" \
    "KEEP_RELEASES=$(printf '%q' "$ORCA_KEEP_RELEASES")" \
    "BACKUP_BEFORE_UPDATE=$(printf '%q' "$ORCA_BACKUP_BEFORE_UPDATE")" \
    "UPDATE_RESTART=$(printf '%q' "$ORCA_UPDATE_RESTART")" \
    "PIN_VERSION=$(printf '%q' "$ORCA_PIN_VERSION")"
}

write_serve_env() {
  if [ "$DRY_RUN" -eq 0 ]; then
    mkdir -p "$CONFIG_DIR"
  fi
  local docker_host="" extras=""
  if [ -f "$SERVE_ENV" ]; then
    docker_host="$(grep -E '^DOCKER_HOST=' "$SERVE_ENV" 2>/dev/null | tail -n 1 | cut -d= -f2- || true)"
    # Keep user-added variables across reinstalls, but not the ones we manage.
    extras="$(grep -E '^[A-Za-z_][A-Za-z0-9_]*=' "$SERVE_ENV" 2>/dev/null \
      | grep -Ev '^(PATH|DOCKER_HOST|ORCA_[A-Z0-9_]+)=' || true)"
  fi
  # Keep the caller's PATH so tools installed in the user session (node, nvm,
  # agent CLIs) remain available to terminals spawned by the Orca server.
  local path_value
  path_value="$(printf '%s' "$BIN_DIR:$PATH" \
    | awk -v RS=: 'NF && $0 !~ /^\/tmp\/\.mount_/ && !seen[$0]++ {printf "%s%s", sep, $0; sep=":"}')"

  local env_lines=""
  if [ -n "$docker_host" ]; then
    env_lines="DOCKER_HOST=$(printf '%q' "$docker_host")"
  fi
  if [ -n "$extras" ]; then
    [ -n "$env_lines" ] && env_lines+=$'\n'
    env_lines+="$extras"
  fi

  render_template "$TEMPLATE_DIR/serve.env" "$SERVE_ENV" 600 \
    "PATH=$(printf '%q' "$path_value")" \
    "ENV_LINES=$env_lines"
}

write_update_units() {
  render_template "$TEMPLATE_DIR/systemd/orca-update.service" "$UPDATE_SERVICE_UNIT" 644 \
    "UPDATE_BIN=$BIN_DIR/orca-update"
  render_template "$TEMPLATE_DIR/systemd/orca-update.timer" "$UPDATE_TIMER_UNIT" 644
}

write_dropin() {
  render_template "$TEMPLATE_DIR/systemd/10-env.conf" "$DROPIN_FILE" 644
}

# ---------------------------------------------------------------------------
# Network detection
# ---------------------------------------------------------------------------

detect_lan_ip() {
  local ip=""
  if command -v ip >/dev/null 2>&1; then
    ip="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="src") {print $(i+1); exit}}' || true)"
  fi
  if [ -z "$ip" ] && command -v hostname >/dev/null 2>&1; then
    ip="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
  fi
  printf '%s' "$ip"
}

detect_tailscale_ip() {
  local ip=""
  if command -v tailscale >/dev/null 2>&1; then
    ip="$(tailscale ip -4 2>/dev/null | head -n 1 || true)"
  fi
  if [ -z "$ip" ] && command -v ip >/dev/null 2>&1; then
    ip="$(ip -4 -o addr show dev tailscale0 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="inet") {split($(i+1),a,"/"); print a[1]; exit}}' || true)"
  fi
  printf '%s' "$ip"
}

refresh_network_candidates() {
  local lan ts
  lan="$(detect_lan_ip)"
  ts="$(detect_tailscale_ip)"
  if [ -n "$lan" ]; then ORCA_ADDRESS_LAN="$lan"; fi
  if [ -n "$ts" ]; then ORCA_ADDRESS_TAILSCALE="$ts"; fi
}

resolve_address() {
  local mode="$1"
  case "$mode" in
    lan)
      if [ -n "$ORCA_ADDRESS_LAN" ]; then printf '%s' "$ORCA_ADDRESS_LAN"; return 0; fi
      local ip; ip="$(detect_lan_ip)"; [ -n "$ip" ] && { printf '%s' "$ip"; return 0; }
      return 1
      ;;
    tailscale)
      if [ -n "$ORCA_ADDRESS_TAILSCALE" ]; then printf '%s' "$ORCA_ADDRESS_TAILSCALE"; return 0; fi
      local ip; ip="$(detect_tailscale_ip)"; [ -n "$ip" ] && { printf '%s' "$ip"; return 0; }
      return 1
      ;;
    manual)
      [ -n "$ORCA_ADDRESS_MANUAL" ] && { printf '%s' "$ORCA_ADDRESS_MANUAL"; return 0; }
      return 1
      ;;
    *)
      return 1
      ;;
  esac
}

effective_address() {
  if [ -n "$ORCA_PAIRING_ADDRESS" ]; then
    printf '%s' "$ORCA_PAIRING_ADDRESS"
    return 0
  fi
  resolve_address "$ORCA_NET_MODE" 2>/dev/null || true
}

port_listening() {
  local port="$1"
  if command -v ss >/dev/null 2>&1; then
    ss -ltn 2>/dev/null | awk -v p=":$port" '$4 ~ p"$" {found=1} END {exit found?0:1}'
    return
  fi
  if command -v netstat >/dev/null 2>&1; then
    netstat -ltn 2>/dev/null | awk -v p=":$port" '$4 ~ p"$" {found=1} END {exit found?0:1}'
    return
  fi
  return 1
}
