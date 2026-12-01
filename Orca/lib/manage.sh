# shellcheck shell=bash
# Status, service controls, doctor, logs, network, and pairing.
# ---------------------------------------------------------------------------
# Status, doctor, logs
# ---------------------------------------------------------------------------

cmd_start() {
  require_not_root
  load_config
  service_installed || die "Service is not installed. Run install first."
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would start $SERVICE."
    return 0
  fi
  start_service
  if health_check; then
    ok "Orca is running."
  else
    fail "Orca did not become reachable."
    return 1
  fi
}

cmd_stop() {
  load_config
  service_installed || die "Service is not installed."
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would stop $SERVICE."
    return 0
  fi
  stop_service
  ok "Orca service stopped. User data is untouched."
}

cmd_restart() {
  require_not_root
  load_config
  service_installed || die "Service is not installed."
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would restart $SERVICE."
    return 0
  fi
  restart_service
  if health_check; then
    ok "Orca restarted and is reachable."
  else
    fail "Orca did not become reachable after restart."
    return 1
  fi
}

cmd_status() {
  load_config
  local installed latest="unknown" active="inactive" timer="inactive"
  installed="$(installed_version 2>/dev/null || echo "not installed")"
  if service_active; then active="active"; fi
  if systemctl --user is-active --quiet "$UPDATE_TIMER" 2>/dev/null; then timer="active"; fi
  latest="$(with_loading "Checking latest Orca release" latest_version)" || latest="unavailable"
  local address
  address="$(effective_address || true)"

  if [ "$JSON_OUTPUT" -eq 1 ]; then
    printf '{"installedVersion":"%s","latestVersion":"%s","service":"%s","timer":"%s","port":%s,"networkMode":"%s","pairingAddress":"%s","installDir":"%s"}\n' \
      "$installed" "$latest" "$active" "$timer" "$ORCA_PORT" "$ORCA_NET_MODE" "$address" "$OPT_DIR"
    return 0
  fi

  section "Orca status"
  print_kv "Installed" "$installed"
  print_kv "Latest stable" "$latest"
  print_kv "Service" "$active ($SERVICE)"
  print_kv "Auto-update timer" "$timer"
  print_kv "Port" "$ORCA_PORT"
  print_kv "Port listening" "$(port_listening "$ORCA_PORT" && echo yes || echo no)"
  print_kv "Network mode" "$ORCA_NET_MODE"
  print_kv "Pairing address" "${address:-unknown}"
  print_kv "Install dir" "$OPT_DIR"
  if [ -d "$OPT_DIR" ]; then
    print_kv "Disk usage" "$(du -sh "$OPT_DIR" 2>/dev/null | awk '{print $1}')"
  fi
  if [ -f "$LAST_UPDATE" ]; then
    print_kv "Last update" "$(tr -d '\n' <"$LAST_UPDATE" | sed 's/  */ /g')"
  fi
}

cmd_doctor() {
  require_not_root
  load_config
  local fix=0 failures=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --fix) fix=1; shift ;;
      -h|--help) help_doctor; return 0 ;;
      *) die "Unknown doctor option: $1" ;;
    esac
  done

  section "Orca doctor"
  if command -v systemctl >/dev/null 2>&1 && systemctl --user show-environment >/dev/null 2>&1; then
    ok "systemd user manager is available."
  else
    fail "systemd user manager is not available."; failures=$((failures + 1))
  fi

  if command -v loginctl >/dev/null 2>&1; then
    local linger
    linger="$(loginctl show-user "$USER" -p Linger --value 2>/dev/null || true)"
    if [ "$linger" = "yes" ]; then
      ok "Linger is enabled."
    else
      warn "Linger is not enabled; service stops at logout."
      warn "Run: loginctl enable-linger $USER"
    fi
  fi

  if [ -n "$(orca_bin 2>/dev/null || true)" ]; then
    ok "orca-ide binary is available."
  else
    fail "orca-ide binary is missing."; failures=$((failures + 1))
  fi

  if [ -L "$OPT_DIR/current" ] && [ -d "$OPT_DIR/current" ]; then
    ok "current symlink is valid ($(installed_version))."
  else
    fail "current symlink is missing or broken."
    failures=$((failures + 1))
    if [ "$fix" -eq 1 ]; then
      local newest
      newest="$(list_releases | tail -n 1)"
      if [ -n "$newest" ]; then switch_current "$newest"; ok "Relinked current to $newest."; fi
    fi
  fi

  if service_active; then
    ok "Service is active."
  else
    warn "Service is not active."
    if [ "$fix" -eq 1 ] && service_installed; then
      run systemctl --user start "$SERVICE"
      sleep 2
      service_active && ok "Service started." || { fail "Service still inactive."; failures=$((failures + 1)); }
    fi
  fi

  if port_listening "$ORCA_PORT"; then
    ok "Port $ORCA_PORT is listening."
  else
    warn "Port $ORCA_PORT is not listening."
  fi

  if [ -f "$SERVE_ENV" ]; then
    local mode
    mode="$(stat -c '%a' "$SERVE_ENV" 2>/dev/null || echo '')"
    if [ "$mode" = "600" ]; then ok "serve.env permissions are 600."; else
      warn "serve.env permissions are ${mode:-unknown}; fixing to 600."
      if [ "$fix" -eq 1 ] && [ "$DRY_RUN" -eq 0 ]; then chmod 600 "$SERVE_ENV"; fi
    fi
  fi

  if [ -f "$UPDATE_LOCK" ]; then
    if command -v flock >/dev/null 2>&1 && flock -n "$UPDATE_LOCK" true 2>/dev/null; then
      verbose "Update lock file exists but is not held."
    else
      info "Update lock is currently held."
    fi
  fi

  case ":$PATH:" in
    *":$BIN_DIR:"*) ok "$BIN_DIR is in PATH." ;;
    *) warn "$BIN_DIR is not in PATH. Add it to your shell profile." ;;
  esac

  local agent
  for agent in git gh claude codex opencode; do
    if command -v "$agent" >/dev/null 2>&1; then
      ok "CLI found: $agent"
    else
      verbose "CLI not found: $agent"
    fi
  done

  if [ "$fix" -eq 1 ]; then
    install_management_files
    run systemctl --user daemon-reload
  fi

  say ""
  if [ "$failures" -eq 0 ]; then
    ok "No blocking problems found."
  else
    fail "$failures blocking problem(s) found."
    return 1
  fi
}

cmd_logs() {
  local follow=0 errors=0 since=""
  while [ $# -gt 0 ]; do
    case "$1" in
      -f|--follow) follow=1; shift ;;
      --errors) errors=1; shift ;;
      --since) since="${2:-}"; shift 2 ;;
      -h|--help) help_logs; return 0 ;;
      *) die "Unknown logs option: $1" ;;
    esac
  done
  local -a args
  args=(--user -u "$SERVICE" -u "$UPDATE_SERVICE" --no-pager)
  [ "$follow" -eq 1 ] && args+=(-f)
  [ "$errors" -eq 1 ] && args+=(-p err)
  [ -n "$since" ] && args+=(--since "$since")
  command -v journalctl >/dev/null 2>&1 || die "journalctl not found."
  journalctl "${args[@]}"
}

# ---------------------------------------------------------------------------
# Network, pair, auto-update
# ---------------------------------------------------------------------------

cmd_network() {
  require_not_root
  load_config
  local sub="${1:-status}"
  [ $# -gt 0 ] && shift

  case "$sub" in
    status)
      refresh_network_candidates
      section "Orca network"
      print_kv "Mode" "$ORCA_NET_MODE"
      print_kv "Active address" "$(effective_address || echo unknown)"
      print_kv "LAN candidate" "${ORCA_ADDRESS_LAN:-none}"
      print_kv "Tailscale candidate" "${ORCA_ADDRESS_TAILSCALE:-none}"
      print_kv "Manual address" "${ORCA_ADDRESS_MANUAL:-none}"
      ;;
    use)
      local target="${1:-}"
      case "$target" in
        lan|tailscale)
          ORCA_NET_MODE="$target"
          refresh_network_candidates
          local addr
          addr="$(resolve_address "$target" || true)"
          [ -n "$addr" ] || die "No address available for mode $target."
          ORCA_PAIRING_ADDRESS="$addr"
          ;;
        *)
          valid_address "$target" || die "Usage: orca-server network use lan|tailscale|<address>"
          ORCA_NET_MODE="manual"
          ORCA_ADDRESS_MANUAL="$target"
          ORCA_PAIRING_ADDRESS="$target"
          ;;
      esac
      write_install_conf
      ok "Network mode set to $ORCA_NET_MODE ($ORCA_PAIRING_ADDRESS)."
      if [ "${2:-}" != "--no-apply" ]; then
        cmd_network apply
      fi
      ;;
    apply)
      [ -n "$ORCA_PAIRING_ADDRESS" ] || die "No pairing address configured."
      if [ "$DRY_RUN" -eq 1 ]; then
        info "Would regenerate $SERVICE with address $ORCA_PAIRING_ADDRESS and restart."
        return 0
      fi
      install_service "$ORCA_PAIRING_ADDRESS"
      restart_service
      if health_check; then
        ok "Network apply succeeded ($ORCA_PAIRING_ADDRESS)."
      else
        fail "Network apply health check failed."
        return 1
      fi
      ;;
    detect)
      refresh_network_candidates
      printf 'lan=%s\ntailscale=%s\n' "${ORCA_ADDRESS_LAN:-}" "${ORCA_ADDRESS_TAILSCALE:-}"
      ;;
    -h|--help|help)
      help_network
      ;;
    *)
      die "Unknown network command: $sub"
      ;;
  esac
}

cmd_pair() {
  require_not_root
  load_config
  local mobile=0 relay=0 rotate=0 grant=0 address=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --mobile) mobile=1; shift ;;
      --relay) relay=1; shift ;;
      --rotate) rotate=1; shift ;;
      --grant-desktop-control) grant=1; shift ;;
      --address) address="${2:-}"; shift 2 ;;
      -h|--help) help_pair; return 0 ;;
      *) die "Unknown pair option: $1" ;;
    esac
  done
  [ -n "$address" ] || address="$(effective_address || true)"
  local binary
  binary="$(orca_bin 2>/dev/null || true)"
  [ -n "$binary" ] || die "orca-ide binary not found."
  if ! service_active; then
    warn "Orca service is not active; starting it first."
    run systemctl --user start "$SERVICE" || die "Could not start $SERVICE."
  fi
  local -a args
  args=(pair)
  [ "$mobile" -eq 1 ] && args+=(--mobile)
  [ "$relay" -eq 1 ] && args+=(--relay)
  [ "$rotate" -eq 1 ] && args+=(--rotate)
  [ "$grant" -eq 1 ] && args+=(--grant-desktop-control)
  [ -n "$address" ] && args+=(--address "$address")
  "$binary" "${args[@]}"
}
