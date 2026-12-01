#!/usr/bin/env bash
#
# Orca headless setup and manager for Linux
#
# Installs and manages the Orca headless server tarball entirely in $HOME:
# versioned releases under ~/.local/opt/orca, management commands in
# ~/.local/bin, a systemd user service, and an optional auto-update timer.
#
# No sudo, no system-wide changes, no AppImage.
#
# Commands: install, update, rollback, start, stop, restart, status, doctor,
#           network, pair, auto-update, backup, restore, logs, config,
#           cleanup, self-update, uninstall, version, help
#
# Run without arguments for the interactive menu.

set -Eeuo pipefail

SCRIPT_VERSION="0.1.0"
SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(cd -- "$(dirname -- "$SCRIPT_PATH")" && pwd)"
SCRIPT_NAME="$(basename -- "$SCRIPT_PATH")"

# ---------------------------------------------------------------------------
# Defaults and paths
# ---------------------------------------------------------------------------

HOME_DIR="${HOME:?HOME is not set}"
UID_NUM="$(id -u)"
ARCH_RAW="$(uname -m)"

XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME_DIR/.config}"
XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME_DIR/.local/state}"
XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME_DIR/.cache}"
BIN_DIR="${XDG_BIN_HOME:-$HOME_DIR/.local/bin}"
OPT_DIR="${ORCA_INSTALL_DIR:-$HOME_DIR/.local/opt/orca}"
CONFIG_DIR="$XDG_CONFIG_HOME/orca"
STATE_DIR="$XDG_STATE_HOME/orca"
CACHE_DIR="$XDG_CACHE_HOME/orca"
UNIT_DIR="$XDG_CONFIG_HOME/systemd/user"

INSTALL_CONF="$CONFIG_DIR/install.conf"
SERVE_ENV="$CONFIG_DIR/serve.env"
SERVICE="orca-serve.service"
SERVICE_UNIT="$UNIT_DIR/$SERVICE"
DROPIN_DIR="$UNIT_DIR/$SERVICE.d"
DROPIN_FILE="$DROPIN_DIR/10-env.conf"
UPDATE_SERVICE="orca-update.service"
UPDATE_TIMER="orca-update.timer"
UPDATE_SERVICE_UNIT="$UNIT_DIR/$UPDATE_SERVICE"
UPDATE_TIMER_UNIT="$UNIT_DIR/$UPDATE_TIMER"
UPDATE_LOCK="$STATE_DIR/update.lock"
UPDATE_LOG="$STATE_DIR/update.log"
LAST_UPDATE="$STATE_DIR/last-update.json"
BACKUP_DIR="$STATE_DIR/backups"

# Values persisted in install.conf. These are defaults only.
ORCA_CHANNEL="stable"
ORCA_PORT="6768"
ORCA_NET_MODE="lan"
ORCA_ADDRESS_LAN=""
ORCA_ADDRESS_TAILSCALE=""
ORCA_ADDRESS_MANUAL=""
ORCA_PAIRING_ADDRESS=""
ORCA_AUTO_UPDATE="1"
ORCA_UPDATE_INTERVAL="6h"
ORCA_UPDATE_WINDOW="03:00-05:00"
ORCA_KEEP_RELEASES="3"
ORCA_BACKUP_BEFORE_UPDATE="1"
ORCA_UPDATE_RESTART="1"
ORCA_BIND_ADDRESS=""
ORCA_PIN_VERSION=""

# CLI state
COMMAND=""
DRY_RUN=0
ASSUME_YES=0
FORCE=0
VERBOSE=0
NO_COLOR_FLAG=0
JSON_OUTPUT=0
HELP_REQUESTED=0
ARGS=()

IS_TTY=0
USE_COLOR=0
IS_UTF8=0

C_RESET=""
C_BOLD=""
C_DIM=""
C_RED=""
C_GREEN=""
C_YELLOW=""
C_BLUE=""
C_CYAN=""
C_REVERSE=""
SYM_OK="[ok]"
SYM_WARN="[warn]"
SYM_FAIL="[fail]"
SYM_ARROW="->"

LOG_DIR=""
LOG_FILE=""
SUMMARY_FILE=""

# ---------------------------------------------------------------------------
# Locate libraries and templates
# ---------------------------------------------------------------------------

INSTALL_LIB_DIR="$HOME_DIR/.local/lib/orca/lib"
INSTALL_TEMPLATE_DIR="$HOME_DIR/.local/lib/orca/templates"

if [ -n "${ORCA_LIB_DIR:-}" ] && [ -d "$ORCA_LIB_DIR" ]; then
  LIB_DIR="$ORCA_LIB_DIR"
elif [ -d "$SCRIPT_DIR/lib" ]; then
  LIB_DIR="$SCRIPT_DIR/lib"
elif [ -d "$INSTALL_LIB_DIR" ]; then
  LIB_DIR="$INSTALL_LIB_DIR"
else
  printf 'error: cannot find Orca setup libraries (lib/).\n' >&2
  exit 1
fi

SOURCE_ROOT="$(cd -- "$LIB_DIR/.." && pwd)"
if [ -n "${ORCA_TEMPLATE_DIR:-}" ] && [ -d "$ORCA_TEMPLATE_DIR" ]; then
  TEMPLATE_DIR="$ORCA_TEMPLATE_DIR"
elif [ -d "$SOURCE_ROOT/templates" ]; then
  TEMPLATE_DIR="$SOURCE_ROOT/templates"
else
  printf 'error: cannot find Orca templates (templates/).\n' >&2
  exit 1
fi

# shellcheck source=lib/common.sh
source "$LIB_DIR/common.sh"
# shellcheck source=lib/ui.sh
source "$LIB_DIR/ui.sh"
# shellcheck source=lib/config.sh
source "$LIB_DIR/config.sh"
# shellcheck source=lib/release.sh
source "$LIB_DIR/release.sh"
# shellcheck source=lib/service.sh
source "$LIB_DIR/service.sh"
# shellcheck source=lib/install.sh
source "$LIB_DIR/install.sh"
# shellcheck source=lib/update.sh
source "$LIB_DIR/update.sh"
# shellcheck source=lib/manage.sh
source "$LIB_DIR/manage.sh"
# shellcheck source=lib/backup.sh
source "$LIB_DIR/backup.sh"
# shellcheck source=lib/help.sh
source "$LIB_DIR/help.sh"
# shellcheck source=lib/menu.sh
source "$LIB_DIR/menu.sh"
# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

on_error() {
  local status=$1 line=$2
  # Report once, from the top-level shell, not from every subshell.
  if [ "${BASH_SUBSHELL:-0}" -ne 0 ]; then
    return 0
  fi
  fail "Failed at line $line (exit $status)."
  [ -n "$LOG_FILE" ] && fail "Log: $LOG_FILE"
  exit "$status"
}

parse_global_args() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --dry-run) DRY_RUN=1; shift ;;
      -y|--yes) ASSUME_YES=1; shift ;;
      --force) FORCE=1; shift ;;
      --verbose|-v) VERBOSE=1; shift ;;
      --no-color) NO_COLOR_FLAG=1; shift ;;
      --json) JSON_OUTPUT=1; shift ;;
      -h|--help) HELP_REQUESTED=1; shift ;;
      --version)
        if [ -z "$COMMAND" ]; then COMMAND="version"; else ARGS+=("$1"); fi
        shift
        ;;
      --) shift; while [ $# -gt 0 ]; do ARGS+=("$1"); shift; done ;;
      -*)
        ARGS+=("$1"); shift
        ;;
      *)
        if [ -z "$COMMAND" ]; then
          COMMAND="$1"
        else
          ARGS+=("$1")
        fi
        shift
        ;;
    esac
  done
}

main() {
  setup_output
  parse_global_args "$@"

  if [ -n "$COMMAND" ]; then
    COMMAND="${COMMAND//-/_}"
  fi

  if [ "$HELP_REQUESTED" -eq 1 ]; then
    case "$COMMAND" in
      install) help_install ;;
      update) help_update ;;
      doctor) help_doctor ;;
      network) help_network ;;
      pair) help_pair ;;
      auto_update) help_auto_update ;;
      backup) help_backup ;;
      config) help_config ;;
      self_update) help_self_update ;;
      uninstall) help_uninstall ;;
      *) usage ;;
    esac
    return 0
  fi

  init_logging
  trap 'on_error $? $LINENO' ERR

  if [ -z "$COMMAND" ]; then
    if [ -t 0 ] && [ -t 1 ]; then
      cmd_interactive
    else
      usage
    fi
    return 0
  fi

  case "$COMMAND" in
    install) cmd_install "${ARGS[@]}" ;;
    update) cmd_update "${ARGS[@]}" ;;
    rollback) cmd_rollback "${ARGS[@]}" ;;
    start) cmd_start "${ARGS[@]}" ;;
    stop) cmd_stop "${ARGS[@]}" ;;
    restart) cmd_restart "${ARGS[@]}" ;;
    status) cmd_status "${ARGS[@]}" ;;
    doctor) cmd_doctor "${ARGS[@]}" || exit $? ;;
    network) cmd_network "${ARGS[@]}" ;;
    pair) cmd_pair "${ARGS[@]}" ;;
    auto_update) cmd_auto_update "${ARGS[@]}" ;;
    backup) cmd_backup "${ARGS[@]}" ;;
    restore) cmd_restore "${ARGS[@]}" ;;
    logs) cmd_logs "${ARGS[@]}" ;;
    config) cmd_config "${ARGS[@]}" ;;
    cleanup) cmd_cleanup "${ARGS[@]}" ;;
    self_update) cmd_self_update "${ARGS[@]}" ;;
    uninstall) cmd_uninstall "${ARGS[@]}" ;;
    version) cmd_version "${ARGS[@]}" ;;
    help|usage) usage ;;
    *) usage; die "Unknown command: $COMMAND" ;;
  esac

  if [ "$JSON_OUTPUT" -eq 0 ] && [ -n "$LOG_FILE" ]; then
    verbose "Log: $LOG_FILE"
  fi
}

main "$@"
