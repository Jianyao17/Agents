# shellcheck shell=bash
# Interactive TUI menu and its submenus.

menu_run() {
  # Run actions on the normal screen so their output stays in scrollback.
  ui_cursor_show
  ui_screen_leave
  local rc=0
  ( "$@" ) || rc=$?
  if [ "$rc" -ne 0 ]; then
    printf '\n%sAction exited with status %s.%s\n' "$C_YELLOW" "$rc" "$C_RESET"
  fi
  ui_pause
  if [ "${UI_EXIT:-0}" -eq 0 ]; then
    ui_screen_enter
    ui_cursor_hide
  fi
}

menu_network() {
  local addr choice
  while true; do
    load_config
    addr="$(effective_address 2>/dev/null || true)"
    ui_choose "Network  ${ORCA_NET_MODE} / ${addr:-none}" \
      "Use LAN address" \
      "Use Tailscale address" \
      "Set manual address" \
      "Show network status" \
      "Apply and restart"
    choice=$UI_CHOICE
    if [ "$choice" -lt 0 ]; then return 0; fi
    case "$choice" in
      0) menu_run cmd_network use lan ;;
      1) menu_run cmd_network use tailscale ;;
      2)
        ui_prompt "Manual address (host or IP):"
        if [ -n "$UI_INPUT" ]; then
          menu_run cmd_network use "$UI_INPUT"
        fi
        ;;
      3) menu_run cmd_network status ;;
      4) menu_run cmd_network apply ;;
    esac
  done
}

menu_auto_update() {
  local choice state
  while true; do
    load_config
    state="inactive"
    if systemctl --user is-active --quiet "$UPDATE_TIMER" 2>/dev/null; then state="active"; fi
    ui_choose "Auto-update  timer $state" \
      "Enable timer" \
      "Disable timer" \
      "Show status"
    choice=$UI_CHOICE
    if [ "$choice" -lt 0 ]; then return 0; fi
    case "$choice" in
      0) menu_run cmd_auto_update on ;;
      1) menu_run cmd_auto_update off ;;
      2) menu_run cmd_auto_update status ;;
    esac
  done
}

menu_pair() {
  local choice
  while true; do
    ui_choose "Pair a device" \
      "Desktop link" \
      "Mobile QR / link" \
      "Rotate pairing offer" \
      "Allow desktop control"
    choice=$UI_CHOICE
    if [ "$choice" -lt 0 ]; then return 0; fi
    case "$choice" in
      0) menu_run cmd_pair ;;
      1) menu_run cmd_pair --mobile ;;
      2) menu_run cmd_pair --rotate ;;
      3) menu_run cmd_pair --grant-desktop-control ;;
    esac
  done
}

menu_backup() {
  local choice
  while true; do
    ui_choose "Backup and restore" \
      "Create backup" \
      "Create backup including data" \
      "Restore from archive"
    choice=$UI_CHOICE
    if [ "$choice" -lt 0 ]; then return 0; fi
    case "$choice" in
      0) menu_run cmd_backup ;;
      1) menu_run cmd_backup --include-data ;;
      2)
        ui_prompt "Archive path:"
        if [ -n "$UI_INPUT" ]; then
          menu_run cmd_restore "$UI_INPUT"
        fi
        ;;
    esac
  done
}

menu_logs() {
  local choice
  while true; do
    ui_choose "Logs" \
      "Recent logs (30 minutes)" \
      "Recent errors (30 minutes)" \
      "Logs since boot"
    choice=$UI_CHOICE
    if [ "$choice" -lt 0 ]; then return 0; fi
    case "$choice" in
      0) menu_run cmd_logs --since "30 min ago" ;;
      1) menu_run cmd_logs --errors --since "30 min ago" ;;
      2) menu_run cmd_logs --since boot ;;
    esac
  done
}

menu_uninstall() {
  ui_choose "Uninstall Orca" \
    "Remove Orca, keep data" \
    "Remove Orca and purge data"
  case "$UI_CHOICE" in
    0) menu_run cmd_uninstall ;;
    1) menu_run cmd_uninstall --purge ;;
    *) return 0 ;;
  esac
}

cmd_interactive() {
  load_config
  ui_init
  ui_screen_enter
  ui_cursor_hide
  UI_EXIT=0
  trap 'ui_cursor_show; ui_screen_leave' EXIT
  trap 'exit 130' INT

  local installed service timer mode address
  while true; do
    if [ "$UI_EXIT" -eq 1 ]; then return 0; fi
    load_config
    installed="$(installed_version 2>/dev/null || echo "not installed")"
    service="inactive"
    if service_active; then service="active"; fi
    timer="inactive"
    if systemctl --user is-active --quiet "$UPDATE_TIMER" 2>/dev/null; then timer="active"; fi
    mode="$ORCA_NET_MODE"
    address="$(effective_address 2>/dev/null || true)"

    ui_main_menu "$installed" "$service" "$timer" "$mode" "$address"
    case "$MENU_CHOICE" in
      0) menu_run cmd_install ;;
      1) menu_run cmd_update ;;
      2) menu_auto_update ;;
      3) menu_run cmd_status ;;
      4) menu_run cmd_doctor ;;
      5) menu_network ;;
      6) menu_pair ;;
      7) menu_backup ;;
      8) menu_logs ;;
      9) menu_uninstall ;;
      10|*) return 0 ;;
    esac
  done
}
