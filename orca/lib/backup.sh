# shellcheck shell=bash
# Backup, restore, config, cleanup, self-update, and uninstall.
# ---------------------------------------------------------------------------
# Backup, restore, config, cleanup
# ---------------------------------------------------------------------------

cmd_backup() {
  load_config
  local out="" quiet=0 include_data=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --out) out="${2:-}"; shift 2 ;;
      --quiet) quiet=1; shift ;;
      --include-data) include_data=1; shift ;;
      -h|--help) help_backup; return 0 ;;
      *) die "Unknown backup option: $1" ;;
    esac
  done
  [ -n "$out" ] || out="$HOME_DIR/orca-backup-$(date +%Y%m%d-%H%M%S).tar.gz"
  local tmp
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/orca-backup.XXXXXX")"
  mkdir -p "$tmp/config" "$tmp/systemd"
  [ -f "$INSTALL_CONF" ] && cp -a "$INSTALL_CONF" "$tmp/config/" 2>/dev/null || true
  [ -f "$SERVE_ENV" ] && cp -a "$SERVE_ENV" "$tmp/config/" 2>/dev/null || true
  [ -f "$SERVICE_UNIT" ] && cp -a "$SERVICE_UNIT" "$tmp/systemd/" 2>/dev/null || true
  [ -f "$DROPIN_FILE" ] && cp -a "$DROPIN_FILE" "$tmp/systemd/" 2>/dev/null || true
  [ -f "$UPDATE_SERVICE_UNIT" ] && cp -a "$UPDATE_SERVICE_UNIT" "$tmp/systemd/" 2>/dev/null || true
  [ -f "$UPDATE_TIMER_UNIT" ] && cp -a "$UPDATE_TIMER_UNIT" "$tmp/systemd/" 2>/dev/null || true
  if [ "$include_data" -eq 1 ] && [ -d "$CONFIG_DIR" ]; then
    warn "Including $CONFIG_DIR. Stop Orca first for a consistent database copy."
    cp -a "$CONFIG_DIR" "$tmp/config/orca-data" 2>/dev/null || true
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would create backup $out"
    rm -rf "$tmp"
    return 0
  fi
  tar -czf "$out" -C "$tmp" .
  rm -rf "$tmp"
  chmod 600 "$out" 2>/dev/null || true
  [ "$quiet" -eq 0 ] && ok "Backup written to $out"
  log_file "backup: $out"
}

cmd_restore() {
  require_not_root
  local archive="${1:-}"
  [ -n "$archive" ] || die "Usage: orca-server restore <archive.tar.gz>"
  [ -f "$archive" ] || die "Backup file not found: $archive"
  if tar -tzf "$archive" 2>/dev/null | grep -Eq '(^/|(^|/)\.\./)'; then
    die "Archive contains unsafe absolute or parent paths: $archive"
  fi
  local tmp
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/orca-restore.XXXXXX")"
  tar -xzf "$archive" -C "$tmp"
  if [ ! -f "$tmp/config/install.conf" ] && [ ! -f "$tmp/config/serve.env" ]; then
    rm -rf "$tmp"
    die "Archive does not look like an Orca backup."
  fi
  section "Restore plan"
  say "  Archive: $archive"
  say "  Config:  $CONFIG_DIR"
  say "  Units:   $UNIT_DIR"
  confirm "Restore these files?" || { rm -rf "$tmp"; info "Cancelled."; return 0; }
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would restore config and units from $archive."
    rm -rf "$tmp"
    return 0
  fi
  cmd_backup --quiet --out "$BACKUP_DIR/pre-restore-$(date +%Y%m%d-%H%M%S).tar.gz" || true
  mkdir -p "$CONFIG_DIR" "$UNIT_DIR" "$DROPIN_DIR"
  [ -f "$tmp/config/install.conf" ] && cp -a "$tmp/config/install.conf" "$INSTALL_CONF"
  [ -f "$tmp/config/serve.env" ] && cp -a "$tmp/config/serve.env" "$SERVE_ENV"
  [ -f "$tmp/systemd/orca-serve.service" ] && cp -a "$tmp/systemd/orca-serve.service" "$SERVICE_UNIT"
  [ -f "$tmp/systemd/10-env.conf" ] && cp -a "$tmp/systemd/10-env.conf" "$DROPIN_FILE"
  [ -f "$tmp/systemd/orca-update.service" ] && cp -a "$tmp/systemd/orca-update.service" "$UPDATE_SERVICE_UNIT"
  [ -f "$tmp/systemd/orca-update.timer" ] && cp -a "$tmp/systemd/orca-update.timer" "$UPDATE_TIMER_UNIT"
  rm -rf "$tmp"
  chmod 600 "$INSTALL_CONF" "$SERVE_ENV" 2>/dev/null || true
  run systemctl --user daemon-reload
  load_config
  if service_installed; then
    restart_service
    health_check && ok "Restore applied and service is healthy." || warn "Restore applied but health check failed."
  else
    ok "Restore applied."
  fi
}

cmd_config() {
  load_config
  local edit=0 apply=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --edit) edit=1; shift ;;
      --apply) apply=1; shift ;;
      -h|--help) help_config; return 0 ;;
      *) die "Unknown config option: $1" ;;
    esac
  done
  if [ "$edit" -eq 1 ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      info "Would open $INSTALL_CONF in ${EDITOR:-vi}."
      return 0
    fi
    local editor="${EDITOR:-vi}"
    "$editor" "$INSTALL_CONF"
    # shellcheck disable=SC1090
    source "$INSTALL_CONF"
    valid_port "$ORCA_PORT" || die "Invalid port in install.conf: $ORCA_PORT"
    valid_address "$ORCA_PAIRING_ADDRESS" || die "Invalid pairing address in install.conf: $ORCA_PAIRING_ADDRESS"
    ok "Config syntax looks valid."
  fi
  if [ "$apply" -eq 1 ]; then
    valid_port "$ORCA_PORT" || die "Invalid port in install.conf: $ORCA_PORT"
    case "$ORCA_NET_MODE" in lan|tailscale|manual) ;; *) die "Invalid network mode in install.conf: $ORCA_NET_MODE" ;; esac
    valid_address "$ORCA_PAIRING_ADDRESS" || die "Invalid pairing address in install.conf: $ORCA_PAIRING_ADDRESS"
    if [ "$DRY_RUN" -eq 1 ]; then
      info "Would regenerate $SERVICE and restart Orca."
      return 0
    fi
    install_service "$ORCA_PAIRING_ADDRESS"
    restart_service
    health_check && ok "Config applied." || fail "Config applied but health check failed."
    return 0
  fi
  section "Orca config"
  say "  install.conf: $INSTALL_CONF"
  say "  serve.env:    $SERVE_ENV"
  say "  unit:         $SERVICE_UNIT"
  say ""
  [ -f "$INSTALL_CONF" ] && sed 's/^/  /' "$INSTALL_CONF"
}

cmd_cleanup() {
  load_config
  assert_safe_opt_dir
  section "Cleanup"
  local before after
  before="$(du -sh "$OPT_DIR" 2>/dev/null | awk '{print $1}' || echo '?')"
  prune_releases
  if [ -d "$OPT_DIR/downloads" ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      info "Would remove cached downloads in $OPT_DIR/downloads."
    else
      find "$OPT_DIR/downloads" -mindepth 1 -maxdepth 1 -type d -exec rm -rf {} + 2>/dev/null || true
    fi
  fi
  after="$(du -sh "$OPT_DIR" 2>/dev/null | awk '{print $1}' || echo '?')"
  ok "Cleanup complete ($before -> $after)."
}

# ---------------------------------------------------------------------------
# Self-update and uninstall
# ---------------------------------------------------------------------------

cmd_self_update() {
  local from=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --from) from="${2:-}"; shift 2 ;;
      -h|--help) help_self_update; return 0 ;;
      *) die "Unknown self-update option: $1" ;;
    esac
  done
  if [ -z "$from" ]; then
    if [ -f "$SCRIPT_DIR/setup-orca.sh" ]; then
      from="$SCRIPT_DIR/setup-orca.sh"
    else
      die "No source tree found. Use --from /path/to/Orca/setup-orca.sh."
    fi
  fi
  [ -f "$from" ] || die "Source script not found: $from"

  local from_root
  from_root="$(cd -- "$(dirname -- "$from")" && pwd)"
  [ -d "$from_root/lib" ] || die "Source tree has no lib/ next to $from."
  [ -d "$from_root/templates" ] || die "Source tree has no templates/ next to $from."

  bash -n "$from" || die "Source script has syntax errors."
  local f
  for f in "$from_root"/lib/*.sh; do
    bash -n "$f" || die "Syntax error in $f."
  done

  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would copy $from to $BIN_DIR/orca-server and orca-setup."
    info "Would copy $from_root/lib and $from_root/templates to $HOME_DIR/.local/lib/orca."
    return 0
  fi
  if [ "$(readlink -f "$from")" != "$(readlink -f "$BIN_DIR/orca-server" 2>/dev/null || true)" ]; then
    install -m 755 "$from" "$BIN_DIR/orca-server"
  fi
  if [ "$(readlink -f "$from")" != "$(readlink -f "$BIN_DIR/orca-setup" 2>/dev/null || true)" ]; then
    install -m 755 "$from" "$BIN_DIR/orca-setup"
  fi
  mkdir -p "$INSTALL_LIB_DIR" "$INSTALL_TEMPLATE_DIR"
  cp -a "$from_root/lib/." "$INSTALL_LIB_DIR/"
  cp -a "$from_root/templates/." "$INSTALL_TEMPLATE_DIR/"
  ok "Management scripts, libraries, and templates updated from $from."
}

cmd_uninstall() {
  require_not_root
  load_config
  assert_safe_opt_dir
  local purge=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --purge) purge=1; shift ;;
      --keep-data) purge=0; shift ;;
      --yes) ASSUME_YES=1; shift ;;
      -h|--help) help_uninstall; return 0 ;;
      *) die "Unknown uninstall option: $1" ;;
    esac
  done

  # --force is the explicit non-interactive form: it also accepts the plan.
  if [ "$FORCE" -eq 1 ]; then
    ASSUME_YES=1
  fi

  section "Uninstall plan"
  say "  Stop and remove the Orca systemd user service and update timer."
  say "  Remove management commands from $BIN_DIR."
  say "  Remove management libraries from $HOME_DIR/.local/lib/orca."
  say "  Remove releases under $OPT_DIR."
  if [ "$purge" -eq 1 ]; then
    say "  ${C_RED}Remove user data in $CONFIG_DIR and $STATE_DIR.${C_RESET}"
  else
    say "  Keep user data in $CONFIG_DIR and $STATE_DIR."
  fi
  say "  /opt/orca is not touched."
  say ""
  confirm "Proceed with uninstall?" || { info "Cancelled."; return 0; }
  if [ "$purge" -eq 1 ]; then
    confirm_typed "PURGE" "This permanently deletes Orca user data." || { info "Cancelled."; return 0; }
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would stop/disable $SERVICE and $UPDATE_TIMER."
    info "Would remove management commands, libraries, and $OPT_DIR."
    [ "$purge" -eq 1 ] && info "Would purge $CONFIG_DIR and $STATE_DIR."
    return 0
  fi

  if systemctl --user list-unit-files "$UPDATE_TIMER" >/dev/null 2>&1; then
    systemctl --user disable --now "$UPDATE_TIMER" 2>/dev/null || true
  fi
  if service_installed; then
    systemctl --user disable --now "$SERVICE" 2>/dev/null || true
  fi

  local binary
  binary="$(orca_bin 2>/dev/null || true)"
  if [ -n "$binary" ]; then
    "$binary" serve service uninstall >/dev/null 2>&1 || true
  fi
  rm -f "$SERVICE_UNIT" "$UPDATE_SERVICE_UNIT" "$UPDATE_TIMER_UNIT"
  rm -rf "$DROPIN_DIR"

  local f
  for f in orca-server orca-update orca-setup orca-ide; do
    if [ -e "$BIN_DIR/$f" ] || [ -L "$BIN_DIR/$f" ]; then
      mkdir -p "$BACKUP_DIR"
      cp -a "$BIN_DIR/$f" "$BACKUP_DIR/$f.$(date +%Y%m%d-%H%M%S).bak" 2>/dev/null || true
      rm -f "$BIN_DIR/$f"
    fi
  done

  systemctl --user daemon-reload 2>/dev/null || true
  rm -rf "$HOME_DIR/.local/lib/orca" "$OPT_DIR"

  if [ "$purge" -eq 1 ]; then
    rm -rf "$CONFIG_DIR" "$STATE_DIR"
    ok "Orca binaries and user data removed."
  else
    ok "Orca binaries removed; data kept in $CONFIG_DIR and $STATE_DIR."
  fi
}
