# shellcheck shell=bash
# Install transaction: plan, download, activate, and summarize.
# ---------------------------------------------------------------------------
# Install and update transactions
# ---------------------------------------------------------------------------

activate_release() {
  local version="$1" previous="$2" address="$3"
  switch_current "$version"
  install_service "$address"
  start_service
  if health_check; then
    ok "Orca $version is healthy."
    return 0
  fi
  warn "Health check failed after switching to $version."
  if [ -n "$previous" ] && [ "$previous" != "$version" ] && [ -d "$OPT_DIR/releases/$previous" ]; then
    warn "Rolling back to $previous..."
    switch_current "$previous"
    restart_service
    if health_check; then
      ok "Rollback to $previous is healthy."
    else
      fail "Rollback health check also failed."
    fi
  fi
  return 1
}

install_agent_instructions() {
  if [ -f "$SCRIPT_DIR/AGENTS.md" ]; then
    mkdir -p "$HOME_DIR/.agents"
    install -m 644 "$SCRIPT_DIR/AGENTS.md" "$HOME_DIR/.agents/AGENTS.md"
    ok "Installed agent instructions to $HOME_DIR/.agents/AGENTS.md."
  else
    warn "No AGENTS.md found next to the setup script; skipping agent instructions."
  fi
}

cmd_install() {
  require_not_root
  require_linux
  require_systemd_user
  require_cmd tar
  require_cmd sha256sum
  asset_arch >/dev/null || die "Unsupported architecture: $ARCH_RAW"
  load_config
  assert_safe_opt_dir

  local version="" port="" mode="" address="" auto_update="" force_install="$FORCE" mode_given=0 opts_given=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --version) version="${2:-}"; shift 2 ;;
      --port) port="${2:-}"; opts_given=1; shift 2 ;;
      --network) mode="${2:-}"; mode_given=1; opts_given=1; shift 2 ;;
      --address) address="${2:-}"; opts_given=1; shift 2 ;;
      --auto-update) auto_update="${2:-}"; opts_given=1; shift 2 ;;
      --force) force_install=1; FORCE=1; shift ;;
      -h|--help) help_install; return 0 ;;
      *) die "Unknown install option: $1" ;;
    esac
  done

  [ -n "$version" ] && ORCA_VERSION_OVERRIDE="$version" || ORCA_VERSION_OVERRIDE=""
  [ -n "$port" ] && ORCA_PORT="$port"
  [ -n "$mode" ] && ORCA_NET_MODE="$mode"
  if [ -n "$auto_update" ]; then
    case "$auto_update" in on) ORCA_AUTO_UPDATE="1" ;; off) ORCA_AUTO_UPDATE="0" ;; *) die "Invalid --auto-update value: $auto_update" ;; esac
  fi

  valid_port "$ORCA_PORT" || die "Invalid port: $ORCA_PORT"
  case "$ORCA_NET_MODE" in lan|tailscale|manual) ;; *) die "Invalid network mode: $ORCA_NET_MODE" ;; esac
  if [ -n "$address" ]; then
    valid_address "$address" || die "Invalid address: $address"
    ORCA_NET_MODE="manual"
    ORCA_ADDRESS_MANUAL="$address"
    ORCA_PAIRING_ADDRESS="$address"
  fi
  refresh_network_candidates
  if [ -z "$ORCA_PAIRING_ADDRESS" ] || [ "$mode_given" -eq 1 ]; then
    ORCA_PAIRING_ADDRESS="$(resolve_address "$ORCA_NET_MODE" || true)"
  fi
  if [ -z "$ORCA_PAIRING_ADDRESS" ]; then
    if [ "$ORCA_NET_MODE" = "tailscale" ]; then
      die "Tailscale address not found. Install/connect Tailscale first, or use --network lan."
    fi
    if [ "$ORCA_NET_MODE" = "manual" ]; then
      die "Manual network mode requires --address <host-or-ip>."
    fi
    warn "No network address detected; using 127.0.0.1. Remote clients will not connect."
    ORCA_PAIRING_ADDRESS="127.0.0.1"
  fi
  valid_address "$ORCA_PAIRING_ADDRESS" || die "Invalid pairing address: $ORCA_PAIRING_ADDRESS"

  if [ -n "$ORCA_VERSION_OVERRIDE" ]; then
    version="$(normalize_version "$ORCA_VERSION_OVERRIDE")"
    valid_version "$version" || die "Invalid version: $ORCA_VERSION_OVERRIDE"
  else
    version="$(with_loading "Resolving latest stable Orca version" latest_version)" \
      || die "Could not determine the latest version. Use --version X.Y.Z."
  fi

  local previous current_same=0
  previous="$(installed_version 2>/dev/null || true)"
  if [ "$previous" = "$version" ]; then current_same=1; fi
  if [ "$current_same" -eq 1 ] && [ "$force_install" -eq 0 ] && [ "$opts_given" -eq 0 ]; then
    info "Orca $version is already active. Use --force to reinstall."
    return 0
  fi

  section "Install plan"
  print_kv "Target release" "$version"
  print_kv "Architecture" "$(asset_arch)"
  print_kv "Install root" "$OPT_DIR"
  print_kv "Management dir" "$BIN_DIR"
  print_kv "Port" "$ORCA_PORT"
  print_kv "Network mode" "$ORCA_NET_MODE"
  print_kv "Pairing address" "$ORCA_PAIRING_ADDRESS"
  print_kv "Service" "$SERVICE"
  print_kv "Auto-update" "$([ "$ORCA_AUTO_UPDATE" = "1" ] && echo yes || echo no)"
  print_kv "Dry run" "$([ "$DRY_RUN" -eq 1 ] && echo yes || echo no)"
  say ""
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Dry run: nothing will be downloaded, written, or restarted."
  fi
  confirm "Proceed with install?" || { info "Cancelled."; return 0; }

  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would install release $version under $OPT_DIR."
    info "Would write $INSTALL_CONF and $SERVE_ENV."
    info "Would create management commands in $BIN_DIR."
    info "Would copy AGENTS.md to $HOME_DIR/.agents/AGENTS.md."
    info "Would install and start $SERVICE on port $ORCA_PORT."
    [ "$ORCA_AUTO_UPDATE" = "1" ] && info "Would enable $UPDATE_TIMER."
    return 0
  fi

  mkdir -p "$OPT_DIR/releases" "$OPT_DIR/downloads" "$CONFIG_DIR" "$STATE_DIR" "$BACKUP_DIR" "$UNIT_DIR"
  chmod 700 "$CONFIG_DIR" "$STATE_DIR" "$BACKUP_DIR" 2>/dev/null || true

  if [ -n "$previous" ]; then
    info "Backing up current config and unit..."
    cmd_backup --quiet --out "$BACKUP_DIR/pre-install-$(date +%Y%m%d-%H%M%S).tar.gz" || warn "Backup failed; continuing."
  fi

  install_release "$version"
  switch_current "$version"
  write_install_conf
  write_serve_env
  install_management_files
  install_agent_instructions
  install_service "$ORCA_PAIRING_ADDRESS"
  start_service
  if ! health_check; then
    fail "Orca $version did not become healthy."
    if [ -n "$previous" ] && [ "$previous" != "$version" ] && [ -d "$OPT_DIR/releases/$previous" ]; then
      switch_current "$previous"
      restart_service
      if health_check; then ok "Rolled back to $previous."; else fail "Rollback health check failed."; fi
    fi
    return 1
  fi
  ok "Orca $version is healthy."

  if [ "$ORCA_AUTO_UPDATE" = "1" ]; then
    install_auto_update
  else
    disable_auto_update
  fi
  write_last_update "installed" "${previous:-none}" "$version" "install"
  print_summary_install "$version"
}

print_summary_install() {
  local version="$1"
  section "Summary"
  say "  Orca $version is installed."
  say "  Service:  systemctl --user status $SERVICE"
  say "  Status:   orca-server status"
  say "  Pair:     orca-server pair --mobile"
  say "  Logs:     orca-server logs -f"
  say "  Log file: $LOG_FILE"
  say "  Summary:  $SUMMARY_FILE"
  say ""
  say "  Pairing address: $ORCA_PAIRING_ADDRESS"
  say "  Remote clients: use $ORCA_PAIRING_ADDRESS:$ORCA_PORT"
  {
    printf 'Orca %s installed\n' "$version"
    printf 'Pairing address: %s\n' "$ORCA_PAIRING_ADDRESS"
    printf 'Port: %s\n' "$ORCA_PORT"
    printf 'Service: %s\n' "$SERVICE"
    printf 'Install dir: %s\n' "$OPT_DIR"
    printf 'Log: %s\n' "$LOG_FILE"
  } >>"$SUMMARY_FILE"
}
