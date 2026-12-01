# shellcheck shell=bash
# systemd service lifecycle, health checks, and management commands.
# ---------------------------------------------------------------------------
# Service and health
# ---------------------------------------------------------------------------

service_installed() {
  [ -f "$SERVICE_UNIT" ]
}

service_active() {
  systemctl --user is-active --quiet "$SERVICE" 2>/dev/null
}

health_check() {
  local binary timeout_s=45 i
  binary="$(orca_bin 2>/dev/null || true)"
  [ -n "$binary" ] || return 1
  for ((i = 0; i < timeout_s; i++)); do
    if service_active; then
      if command -v timeout >/dev/null 2>&1; then
        if timeout 10 "$binary" status --json 2>/dev/null | grep -q '"reachable"[[:space:]]*:[[:space:]]*true'; then
          return 0
        fi
      else
        if "$binary" status --json 2>/dev/null | grep -q '"reachable"[[:space:]]*:[[:space:]]*true'; then
          return 0
        fi
      fi
    fi
    sleep 1
  done
  return 1
}

restart_service() {
  run systemctl --user restart "$SERVICE" || warn "Service restart command failed; checking health anyway."
}

install_service() {
  local address="$1" binary gen_path
  binary="$(orca_bin 2>/dev/null || true)"
  [ -n "$binary" ] || die "orca-ide binary not found. Install a release first."

  if [ "$DRY_RUN" -eq 0 ]; then
    mkdir -p "$UNIT_DIR" "$BACKUP_DIR"
  fi
  if [ -f "$SERVICE_UNIT" ] && [ "$DRY_RUN" -eq 0 ]; then
    cp -a "$SERVICE_UNIT" "$BACKUP_DIR/$SERVICE.$(date +%Y%m%d-%H%M%S).bak"
  fi

  write_dropin
  gen_path="$BIN_DIR/orca-ide"
  link_orca_ide

  info "Generating systemd user service..."
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '%s[dry-run]%s PATH=%s %s serve service install --port %s' \
      "$C_DIM" "$C_RESET" "$BIN_DIR" "$gen_path" "$ORCA_PORT"
    [ -n "$address" ] && printf ' --pairing-address %s' "$address"
    printf '\n'
  else
    local -a args
    args=(serve service install --port "$ORCA_PORT")
    [ -n "$address" ] && args+=(--pairing-address "$address")
    PATH="$BIN_DIR:$PATH" "$gen_path" "${args[@]}"
  fi
  run systemctl --user daemon-reload
}

start_service() {
  run systemctl --user enable --now "$SERVICE" || warn "Service start command failed; checking health anyway."
}

stop_service() {
  if service_installed; then
    run systemctl --user stop "$SERVICE" || warn "Service stop command failed."
  fi
}

write_last_update() {
  local status="$1" from="$2" to="$3" message="${4:-}"
  if [ "$DRY_RUN" -eq 0 ]; then
    mkdir -p "$STATE_DIR"
  fi
  local ts
  ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  local content
  content=$(printf '{\n  "status": "%s",\n  "from": "%s",\n  "to": "%s",\n  "message": "%s",\n  "at": "%s"\n}\n' \
    "$status" "$from" "$to" "${message//\"/\\\"}" "$ts")
  write_file "$LAST_UPDATE" 600 "$content"
  if [ "$DRY_RUN" -eq 0 ]; then
    printf '%s %s\n' "$ts" "$status $from -> $to ${message}" >>"$UPDATE_LOG" 2>/dev/null || true
  fi
}

# ---------------------------------------------------------------------------
# Management files
# ---------------------------------------------------------------------------

link_orca_ide() {
  local gen_path="$BIN_DIR/orca-ide"
  [ "$DRY_RUN" -eq 1 ] && return 0
  if [ ! -x "$OPT_DIR/current/bin/orca-ide" ]; then
    verbose "Skipping $gen_path; no active release yet."
    return 0
  fi
  mkdir -p "$BIN_DIR" "$BACKUP_DIR"
  if [ -e "$gen_path" ] && [ ! -L "$gen_path" ]; then
    warn "Existing $gen_path is not a symlink; backing it up."
    cp -a "$gen_path" "$BACKUP_DIR/orca-ide.$(date +%Y%m%d-%H%M%S).bak" || true
    rm -f "$gen_path"
  fi
  ln -sfn "$OPT_DIR/current/bin/orca-ide" "$gen_path"
}

install_management_files() {
  local src="$SCRIPT_PATH"
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would install $BIN_DIR/orca-server and $BIN_DIR/orca-setup."
    info "Would install libraries in $INSTALL_LIB_DIR and templates in $INSTALL_TEMPLATE_DIR."
    info "Would create $BIN_DIR/orca-update and $BIN_DIR/orca-ide symlink."
    return 0
  fi
  mkdir -p "$BIN_DIR"
  if [ "$src" != "$BIN_DIR/orca-server" ]; then
    install -m 755 "$src" "$BIN_DIR/orca-server"
  fi
  if [ "$src" != "$BIN_DIR/orca-setup" ]; then
    install -m 755 "$src" "$BIN_DIR/orca-setup"
  fi
  if [ "$(readlink -f "$LIB_DIR")" != "$(readlink -f "$INSTALL_LIB_DIR" 2>/dev/null || true)" ]; then
    mkdir -p "$INSTALL_LIB_DIR"
    cp -a "$LIB_DIR/." "$INSTALL_LIB_DIR/"
  fi
  if [ "$(readlink -f "$TEMPLATE_DIR")" != "$(readlink -f "$INSTALL_TEMPLATE_DIR" 2>/dev/null || true)" ]; then
    mkdir -p "$INSTALL_TEMPLATE_DIR"
    cp -a "$TEMPLATE_DIR/." "$INSTALL_TEMPLATE_DIR/"
  fi
  render_template "$TEMPLATE_DIR/orca-update.sh" "$BIN_DIR/orca-update" 755 \
    "BIN_DIR=$BIN_DIR"
  link_orca_ide
  ok "Management commands installed in $BIN_DIR."
}
