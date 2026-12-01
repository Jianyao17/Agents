# shellcheck shell=bash
# Update, rollback, quiet-window scheduling, and auto-update.
acquire_update_lock() {
  command -v flock >/dev/null 2>&1 || return 0
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would acquire $UPDATE_LOCK."
    return 0
  fi
  mkdir -p "$STATE_DIR"
  exec 9>>"$UPDATE_LOCK"
  flock -n 9 || die "Another Orca update is already running (lock: $UPDATE_LOCK)."
}

refresh_active_address() {
  case "$ORCA_NET_MODE" in
    lan|tailscale)
      refresh_network_candidates
      local addr
      addr="$(resolve_address "$ORCA_NET_MODE" || true)"
      if [ -n "$addr" ] && [ "$addr" != "$ORCA_PAIRING_ADDRESS" ]; then
        info "Pairing address changed: ${ORCA_PAIRING_ADDRESS:-none} -> $addr"
        ORCA_PAIRING_ADDRESS="$addr"
        write_install_conf
      fi
      ;;
  esac
}

apply_update() {
  local target="$1" auto_mode="${2:-0}"
  local previous
  previous="$(installed_version 2>/dev/null || true)"
  [ -n "$previous" ] || die "No installed Orca release found. Run install first."
  version_gt "$target" "$previous" || die "Target $target is not newer than installed $previous."
  acquire_update_lock
  refresh_active_address

  if [ "${ORCA_BACKUP_BEFORE_UPDATE:-1}" = "1" ]; then
    mkdir -p "$BACKUP_DIR"
    info "Backing up config before update..."
    cmd_backup --quiet --out "$BACKUP_DIR/pre-update-$(date +%Y%m%d-%H%M%S).tar.gz" || warn "Backup failed; continuing."
  fi

  info "Applying Orca $target (current: $previous)..."
  install_release "$target"
  if ! activate_release "$target" "$previous" "$ORCA_PAIRING_ADDRESS"; then
    write_last_update "failed" "$previous" "$target" "health check failed"
    die "Update to $target failed; see $UPDATE_LOG"
  fi
  prune_releases
  local binary
  binary="$(orca_bin 2>/dev/null || true)"
  if [ -n "$binary" ] && [ "$DRY_RUN" -eq 0 ]; then
    info "Updating skills (best effort)..."
    if command -v timeout >/dev/null 2>&1; then
      timeout 60 "$binary" skills update --all >/dev/null 2>&1 || warn "Skills update failed or timed out; continuing."
    else
      "$binary" skills update --all >/dev/null 2>&1 || warn "Skills update failed; continuing."
    fi
  fi
  write_last_update "updated" "$previous" "$target" "update"
  ok "Updated Orca $previous -> $target."
}

in_quiet_window() {
  local window="${ORCA_UPDATE_WINDOW:-03:00-05:00}" now start end
  case "$window" in
    ''|*[!0-9:-]*) return 0 ;;
  esac
  now="$(date +%H:%M)"
  start="${window%-*}"
  end="${window#*-}"
  if [[ "$start" < "$end" ]]; then
    [[ "$now" > "$start" || "$now" == "$start" ]] && [[ "$now" < "$end" ]]
  else
    [[ "$now" > "$start" || "$now" == "$start" ]] || [[ "$now" < "$end" ]]
  fi
}

cmd_update() {
  require_not_root
  require_linux
  load_config
  local check_only=0 auto_mode=0 force_window=0 target=""

  while [ $# -gt 0 ]; do
    case "$1" in
      --check) check_only=1; shift ;;
      --auto) auto_mode=1; shift ;;
      --force-window) force_window=1; shift ;;
      --to) target="${2:-}"; shift 2 ;;
      --yes) ASSUME_YES=1; shift ;;
      -h|--help) help_update; return 0 ;;
      *) die "Unknown update option: $1" ;;
    esac
  done

  [ "$auto_mode" -eq 1 ] && AUTO_UPDATE_RUN=1 || AUTO_UPDATE_RUN=0
  local installed
  installed="$(installed_version 2>/dev/null || true)"
  [ -n "$installed" ] || die "No installed Orca release found. Run install first."

  if [ -n "$target" ]; then
    target="$(normalize_version "$target")"
    valid_version "$target" || die "Invalid version: $target"
  else
    target="$(with_loading "Checking latest stable Orca release" latest_version)" \
      || die "Could not query GitHub releases."
  fi

  if [ "$auto_mode" -eq 1 ] && [ "$check_only" -eq 0 ] && [ "$force_window" -eq 0 ]; then
    if ! in_quiet_window; then
      if version_gt "$target" "$installed"; then
        write_last_update "pending" "$installed" "$target" "outside quiet window"
        info "Update $target available; will apply during ${ORCA_UPDATE_WINDOW}."
      else
        write_last_update "up-to-date" "$installed" "$installed" "outside quiet window"
        info "Orca $installed is up to date."
      fi
      return 0
    fi
  fi

  if ! version_gt "$target" "$installed"; then
    info "Orca $installed is up to date."
    write_last_update "up-to-date" "$installed" "$installed" "check"
    return 0
  fi

  say "  Installed: $installed"
  say "  Available: $target"
  if [ "$check_only" -eq 1 ]; then
    info "Update available: $installed -> $target"
    write_last_update "pending" "$installed" "$target" "check"
    return 0
  fi

  if [ "$auto_mode" -eq 0 ]; then
    confirm "Update Orca $installed -> $target?" || { info "Cancelled."; return 0; }
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would update Orca $installed -> $target."
    return 0
  fi
  apply_update "$target" "$auto_mode"
}

cmd_rollback() {
  require_not_root
  load_config
  local current previous
  current="$(installed_version 2>/dev/null || true)"
  [ -n "$current" ] || die "No installed Orca release found."
  previous="$(previous_release "$current")"
  [ -n "$previous" ] || die "No previous release available. Install another version first."
  say "  Current:  $current"
  say "  Rollback: $previous"
  confirm "Roll back Orca to $previous?" || { info "Cancelled."; return 0; }
  if [ "$DRY_RUN" -eq 1 ]; then
    info "Would roll back Orca $current -> $previous."
    return 0
  fi
  switch_current "$previous"
  restart_service
  if health_check; then
    write_last_update "rolled-back" "$current" "$previous" "manual rollback"
    ok "Rolled back to $previous."
  else
    fail "Rollback health check failed. Current symlink is $previous; inspect logs."
    return 1
  fi
}

install_auto_update() {
  install_management_files
  write_update_units
  run systemctl --user daemon-reload
  run systemctl --user enable --now "$UPDATE_TIMER"
  ORCA_AUTO_UPDATE="1"
  write_install_conf
  ok "Auto-update enabled (check every 6h, apply in ${ORCA_UPDATE_WINDOW})."
}

disable_auto_update() {
  run systemctl --user disable --now "$UPDATE_TIMER" 2>/dev/null || true
  ORCA_AUTO_UPDATE="0"
  write_install_conf
  ok "Auto-update disabled."
}

cmd_auto_update() {
  require_not_root
  load_config
  local action="${1:-status}"
  case "$action" in
    on)
      [ -n "$(installed_version 2>/dev/null || true)" ] || die "Install Orca first."
      install_auto_update
      ;;
    off) disable_auto_update ;;
    status)
      local state="inactive"
      systemctl --user is-active --quiet "$UPDATE_TIMER" 2>/dev/null && state="active"
      section "Auto-update"
      print_kv "Enabled in config" "$ORCA_AUTO_UPDATE"
      print_kv "Timer" "$state"
      print_kv "Schedule" "03,09,15,21 (apply 03:00-05:00)"
      print_kv "Window" "$ORCA_UPDATE_WINDOW"
      print_kv "Keep releases" "$ORCA_KEEP_RELEASES"
      ;;
    -h|--help|help) help_auto_update ;;
    *) die "Usage: orca-server auto-update on|off|status" ;;
  esac
}
