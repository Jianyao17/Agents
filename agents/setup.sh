#!/usr/bin/env bash
#
# Agent setup: one Linux account per agent, running rootless Docker.
#
#   sudo ./setup.sh provision agent1     user + deps + rootless docker + context
#   ./setup.sh status                    show what is provisioned
#   sudo ./setup.sh remove agent1        stop the docker setup, keep the user
#   sudo ./setup.sh remove agent1 --purge  delete the account and its home too
#
# This file is only the core: colours, output, command runners, the package
# manager, and the loader. Everything else lives in lib/*.sh, and every module
# there is sourced automatically. A module only has to do two things to become
# a new command:
#
#   register "hello <name>" "does something nice"     # one-line help text
#   cmd_hello() { ... }                                # the command itself
#
# Drop such a file into lib/ and `./setup.sh hello` works. No edits here.
#
# Root is needed for users, packages, and lingering. Inside an agent account
# every command runs as that user, never as root, and the agent is never put
# in the host "docker" group - it only ever sees its own rootless daemon.

set -Eeuo pipefail

VERSION="0.4.0"
SELF="$(basename -- "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="${AGENTS_LIB_DIR:-$SCRIPT_DIR/lib}"

STATE_DIR="${AGENTS_STATE_DIR:-/var/lib/agents}"
REGISTRY="$STATE_DIR/registry"
HOME_ROOT="/home"
DEF_SHELL="/bin/bash"
CTX="rootless"
ROOTLESS_URL="https://get.docker.com/rootless"
SOCK_GUESS="docker.sock"

# CLI state
CMD="" HELP=0 DRY=0 YES=0 VERB=0 SMOKE=0 REPO=0 PURGE=0 FORCE=0
ARGS=()

# Modules fill this in with: register "<command> <args>" "<description>"
COMMANDS=()

# ---------------------------------------------------------------------------
# Colours
# ---------------------------------------------------------------------------

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RESET=$'\033[0m'
  C_BOLD=$'\033[1m'
  C_DIM=$'\033[2m'
  C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_BLUE=$'\033[34m'
  C_CYAN=$'\033[36m'
  SYM_OK="✔"
  SYM_WARN="⚠"
  SYM_FAIL="✘"
  SYM_ARROW="→"
else
  C_RESET="" C_BOLD="" C_DIM="" C_RED="" C_GREEN="" C_YELLOW="" C_BLUE="" C_CYAN=""
  SYM_OK="[ok]"
  SYM_WARN="[warn]"
  SYM_FAIL="[fail]"
  SYM_ARROW="->"
fi

say()   { printf '%s\n' "$*"; }
ok()    { printf ' %s%s%s %s\n' "$C_GREEN" "$SYM_OK" "$C_RESET" "$*"; }
warn()  { printf ' %s%s%s %s\n' "$C_YELLOW" "$SYM_WARN" "$C_RESET" "$*"; }
info()  { printf ' %s%s%s %s\n' "$C_BLUE" "$SYM_ARROW" "$C_RESET" "$*"; }
err()   { printf ' %s%s%s %s\n' "$C_RED" "$SYM_FAIL" "$C_RESET" "$*" >&2; }
die()   { err "$*"; exit 1; }
step()  { printf '\n%s%s%s\n' "$C_BOLD" "$1" "$C_RESET"; }
kv()    { printf '   %-16s %s\n' "$1" "$2"; }
verb()  { [ "$VERB" -eq 1 ] || return 0; printf ' %s%s%s\n' "$C_DIM" "$*" "$C_RESET"; }

on_err() {
  if [ "${BASH_SUBSHELL:-0}" -eq 0 ]; then
    printf ' %s%s%s failed at line %s (exit %s)\n' "$C_RED" "$SYM_FAIL" "$C_RESET" "$2" "$1" >&2
    exit "$1"
  fi
  return 0
}

# ---------------------------------------------------------------------------
# Running things: root-side and agent-side
# ---------------------------------------------------------------------------

run() {
  if [ "$DRY" -eq 1 ]; then
    printf ' %s[dry-run]%s %s\n' "$C_DIM" "$C_RESET" "$(printf '%q ' "$@")"
    return 0
  fi
  verb "+ $*"
  "$@"
}

run_sh() {
  if [ "$DRY" -eq 1 ]; then
    printf ' %s[dry-run]%s %s\n' "$C_DIM" "$C_RESET" "$1"
    return 0
  fi
  verb "+ $1"
  bash -c "$1"
}

# Run a shell snippet as the agent with a clean, explicit environment so no
# root variables leak into the account.
as_sh() {
  local u="$1" c="$2" h uid
  if [ "$DRY" -eq 1 ]; then
    printf ' %s[dry-run]%s %s $ %s\n' "$C_DIM" "$C_RESET" "$u" "$c"
    return 0
  fi
  h="$(home_of "$u")"
  uid="$(uid_of "$u")"
  runuser -u "$u" -- env -i \
    HOME="$h" USER="$u" LOGNAME="$u" \
    PATH="$h/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
    XDG_RUNTIME_DIR="/run/user/$uid" LANG="${LANG:-C.UTF-8}" \
    bash -c "$c"
}

confirm() {
  if [ "$YES" -eq 1 ] || [ "$DRY" -eq 1 ]; then return 0; fi
  [ -t 0 ] || die "No TTY. Re-run with --yes."
  printf '%s [y/N] ' "$1"
  read -r a
  case "$a" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac
}

confirm_typed() {
  if [ "$DRY" -eq 1 ] || [ "$FORCE" -eq 1 ]; then return 0; fi
  [ -t 0 ] || die "Refusing a destructive action without a TTY. Use --force."
  printf '%s\nType %s to continue: ' "$1" "$2"
  read -r a
  [ "$a" = "$2" ] || die "Aborted."
}

# ---------------------------------------------------------------------------
# Agent lookups
# ---------------------------------------------------------------------------

exists() { getent passwd "$1" >/dev/null 2>&1; }
uid_of() { getent passwd "$1" 2>/dev/null | cut -d: -f3 || true; }
gid_of() { getent passwd "$1" 2>/dev/null | cut -d: -f4 || true; }
home_of() { getent passwd "$1" 2>/dev/null | cut -d: -f6 || true; }

sock_of() {
  local uid
  uid="$(uid_of "$1")"
  if [ -z "$uid" ]; then
    printf '/run/user/<uid>/%s' "$SOCK_GUESS"
  else
    printf '/run/user/%s/%s' "$uid" "$SOCK_GUESS"
  fi
}

# Probes report "missing" in dry-run so previews show every install step.
have() {
  if [ "$DRY" -eq 1 ]; then return 1; fi
  as_sh "$1" "command -v $2" >/dev/null 2>&1
}

must_have() {
  if [ "$DRY" -eq 1 ]; then return 0; fi
  have "$1" "$2" || die "$3"
}

# ---------------------------------------------------------------------------
# Package manager
# ---------------------------------------------------------------------------

PM=""
PM_KEY=""

detect_pm() {
  [ -n "$PM" ] && return 0
  local c
  for c in apt-get dnf pacman zypper apk yum; do
    if command -v "$c" >/dev/null 2>&1; then PM="$c"; break; fi
  done
  [ -n "$PM" ] || die "No supported package manager found (apt-get, dnf, pacman, zypper, apk, yum)."
  case "$PM" in
    apt-get)  PM_KEY="apt" ;;
    dnf|yum)  PM_KEY="rpm" ;;
    zypper)   PM_KEY="rpm" ;;
    pacman)   PM_KEY="pacman" ;;
    apk)      PM_KEY="apk" ;;
  esac
  verb "package manager: $PM"
}

pkg_installed() {
  case "$PM_KEY" in
    apt)    dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'install ok installed' ;;
    rpm)    rpm -q "$1" >/dev/null 2>&1 ;;
    pacman) pacman -Q "$1" >/dev/null 2>&1 ;;
    apk)    apk info -e "$1" >/dev/null 2>&1 ;;
    *)      return 1 ;;
  esac
}

# Install one package, silently skipping it when the distro does not ship it.
pm_try() {
  local pkg="$1" cmd
  if pkg_installed "$pkg"; then verb "$pkg already installed"; return 0; fi
  case "$PM_KEY" in
    apt)    cmd="DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends $pkg" ;;
    rpm)    cmd="$PM install -y $pkg" ;;
    pacman) cmd="$PM -S --noconfirm --needed $pkg" ;;
    apk)    cmd="$PM add $pkg" ;;
    *)      return 1 ;;
  esac
  run_sh "$cmd"
}

# Try each candidate until one of them lands.
pm_any() {
  local p
  for p in "$@"; do
    if pm_try "$p"; then return 0; fi
    verb "$p is not available on this distro"
  done
  return 1
}

# Packages every agent account relies on. Safe to call more than once.
ensure_deps() {
  step "Dependencies"
  detect_pm

  local missing=() p
  for p in iptables slirp4netns fuse-overlayfs curl ca-certificates; do
    if ! pkg_installed "$p"; then missing+=("$p"); fi
  done
  if [ "${#missing[@]}" -gt 0 ]; then
    if [ "$PM_KEY" = "apt" ]; then run_sh "apt-get update -q" || true; fi
    for p in "${missing[@]}"; do
      pm_try "$p" || warn "$p is not available here; continuing"
    done
  else
    ok "base packages already installed"
  fi

  # newuidmap/newgidmap are what actually matter for rootless containers.
  if ! command -v newuidmap >/dev/null 2>&1; then
    info "installing newuidmap (uidmap)"
    pm_any uidmap shadow-utils-subid shadow || true
  fi
  command -v newuidmap >/dev/null 2>&1 ||
    die "newuidmap not found; rootless Docker cannot map UIDs. Install uidmap (or shadow) and re-run."
  ok "newuidmap: $(command -v newuidmap)"
}

# ---------------------------------------------------------------------------
# Argument checking, shared by the modules
# ---------------------------------------------------------------------------

NAME=""

require_name() {
  local n="${ARGS[0]-}"
  [ -n "$n" ] || die "Missing agent name. Usage: $SELF $CMD <name>"
  printf '%s' "$n" | grep -Eq '^[a-z][a-z0-9_-]{0,31}$' ||
    die "Invalid name '$n' (lowercase letter first, then letters, digits, - or _)"
  NAME="$n"
}

require_agent_user() {
  require_name
  exists "$NAME" || die "User '$NAME' does not exist. Create it first: sudo $SELF create-user $NAME"
}

require_root() {
  if [ "$DRY" -eq 1 ]; then return 0; fi
  [ "$(id -u)" -eq 0 ] || die "Root is required. Re-run with sudo."
  command -v runuser >/dev/null 2>&1 || die "runuser not found (util-linux)."
}

# ---------------------------------------------------------------------------
# Module registry and usage
# ---------------------------------------------------------------------------

register() {
  COMMANDS+=("$1|$2")
}

command_list_name() {
  printf '%s' "$1" | cut -d' ' -f1
}

show_help() {
  local name fn
  name="$(command_list_name "$CMD")"
  fn="help_$(printf '%s' "$name" | tr '-' '_')"
  if declare -F "$fn" >/dev/null 2>&1; then
    "$fn"
    return 0
  fi
  local line
  for line in "${COMMANDS[@]}"; do
    if [ "${line%%|*}" = "$name" ]; then
      say "$SELF ${line%%|*} — ${line#*|}"
      return 0
    fi
  done
  usage
}

usage() {
  printf '%s\n' "Agent setup: one Linux user per agent, with rootless Docker inside" ""
  printf 'Usage:\n  sudo %s <command> [args] [options]\n\nCommands:\n' "$SELF"
  local line
  for line in "${COMMANDS[@]}"; do
    printf '  %-24s %s\n' "${line%%|*}" "${line#*|}"
  done
  cat <<EOF

Options:
  --dry-run     print every action without changing anything
  -y, --yes     never ask
  -v, --verbose echo the commands as they run
  --smoke       run 'docker run --rm hello-world' to prove it works
  --repo        add Docker's official package repository if needed
  --purge       let 'remove' delete the account and home
  --force       skip the typed REMOVE confirmation
  -h, --help    this text, or help for the command given before it

Help for one command:  $SELF help <command>
Adding a command:      new lib/<file>.sh (register + cmd_<name>) + one source line here
EOF
}

# ---------------------------------------------------------------------------
# Modules
# ---------------------------------------------------------------------------
# Add a file to lib/ plus one source line below. It only needs a cmd_<name>
# function (and a register line for the help text) to become `./setup.sh <name>`.

load_modules() {
  [ -d "$LIB_DIR" ] || die "cannot find modules (lib/): $LIB_DIR"
}

load_modules

# shellcheck source=lib/user.sh
source "$LIB_DIR/user.sh"
# shellcheck source=lib/ssh.sh
source "$LIB_DIR/ssh.sh"
# shellcheck source=lib/docker.sh
source "$LIB_DIR/docker.sh"
# shellcheck source=lib/workspace.sh
source "$LIB_DIR/workspace.sh"
# shellcheck source=lib/instructions.sh
source "$LIB_DIR/instructions.sh"
# shellcheck source=lib/provision.sh
source "$LIB_DIR/provision.sh"
# shellcheck source=lib/tools.sh
source "$LIB_DIR/tools.sh"

# ---------------------------------------------------------------------------

dispatch() {
  local fn
  fn="cmd_$(printf '%s' "$CMD" | tr '-' '_')"

  case "$CMD" in
    ""|usage) usage; return 0 ;;
    help) CMD="${ARGS[0]-}"; if [ -n "$CMD" ]; then show_help; else usage; fi; return 0 ;;
  esac

  if [ "$HELP" -eq 1 ]; then
    show_help
    return 0
  fi
  if declare -F "$fn" >/dev/null 2>&1; then
    "$fn"
  else
    usage >&2
    die "Unknown command: $CMD"
  fi
}

main() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --dry-run) DRY=1 ;;
      -y|--yes) YES=1 ;;
      -v|--verbose) VERB=1 ;;
      --smoke) SMOKE=1 ;;
      --repo) REPO=1 ;;
      --purge) PURGE=1 ;;
      --force) FORCE=1 ;;
      -h|--help) HELP=1 ;;
      --version) CMD=version ;;
      -*) die "Unknown option: $1 (see: $SELF --help)" ;;
      *)
        if [ -z "$CMD" ]; then CMD="$1"; else ARGS+=("$1"); fi
        ;;
    esac
    shift
  done

  if [ "$CMD" = "version" ]; then
    say "agent-setup $VERSION"
    return 0
  fi

  trap 'on_err $? $LINENO' ERR
  dispatch
}

main "$@"
