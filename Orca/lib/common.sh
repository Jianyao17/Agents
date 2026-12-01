# shellcheck shell=bash
# Shared output, logging, prompts, files, and validation helpers.
# ---------------------------------------------------------------------------
# Output helpers
# ---------------------------------------------------------------------------

setup_output() {
  if [ -t 1 ]; then IS_TTY=1; fi
  if [ "$NO_COLOR_FLAG" -eq 0 ] && [ -z "${NO_COLOR:-}" ] && [ "$IS_TTY" -eq 1 ]; then
    USE_COLOR=1
  fi
  case "${LC_ALL:-${LC_CTYPE:-${LANG:-}}}" in
    *UTF-8*|*utf8*|*UTF8*) IS_UTF8=1 ;;
  esac

  if [ "$USE_COLOR" -eq 1 ]; then
    C_RESET=$'\033[0m'
    C_BOLD=$'\033[1m'
    C_DIM=$'\033[2m'
    C_RED=$'\033[31m'
    C_GREEN=$'\033[32m'
    C_YELLOW=$'\033[33m'
    C_BLUE=$'\033[34m'
    C_CYAN=$'\033[36m'
    C_REVERSE=$'\033[7m'
  fi

  if [ "$IS_UTF8" -eq 1 ]; then
    SYM_OK="✔"
    SYM_WARN="⚠"
    SYM_FAIL="✘"
    SYM_ARROW="→"
  fi
}

init_logging() {
  LOG_DIR="$(mktemp -d "${TMPDIR:-${XDG_RUNTIME_DIR:-/tmp}}/orca-setup.XXXXXX")"
  LOG_FILE="$LOG_DIR/setup.log"
  SUMMARY_FILE="$LOG_DIR/summary.txt"
  : >"$LOG_FILE"
  : >"$SUMMARY_FILE"
  chmod 700 "$LOG_DIR"
}

log_file() {
  [ -n "$LOG_FILE" ] || return 0
  printf '%s\n' "$*" >>"$LOG_FILE"
}

say() {
  printf '%s\n' "$*"
  log_file "$*"
}

say_plain() {
  printf '%s\n' "$*"
}

info() {
  say "${C_BLUE}${SYM_ARROW}${C_RESET} $*"
}

ok() {
  say "${C_GREEN}${SYM_OK}${C_RESET} $*"
}

warn() {
  say "${C_YELLOW}${SYM_WARN}${C_RESET} $*"
}

fail() {
  say "${C_RED}${SYM_FAIL}${C_RESET} $*" >&2
}

die() {
  fail "$*"
  exit 1
}

verbose() {
  [ "$VERBOSE" -eq 1 ] || return 0
  say "${C_DIM}$*${C_RESET}"
}

section() {
  say ""
  say "${C_BOLD}$*${C_RESET}"
}

print_header() {
  say "${C_BOLD}Orca Setup${C_RESET} ${C_DIM}v$SCRIPT_VERSION${C_RESET}"
  say "${C_DIM}$(uname -s) $(uname -r) / $ARCH_RAW / user $USER${C_RESET}"
}

print_kv() {
  local key="$1" value="$2"
  printf '  %-22s %s\n' "$key" "$value"
  log_file "  $key $value"
}

confirm() {
  local prompt="${1:-Continue?}"
  if [ "$ASSUME_YES" -eq 1 ]; then
    verbose "auto-confirmed: $prompt"
    return 0
  fi
  if [ ! -t 0 ]; then
    die "Refusing to continue without a TTY. Use --yes for non-interactive mode."
  fi
  local answer
  printf '%s [y/N] ' "$prompt"
  read -r answer
  case "$answer" in
    y|Y|yes|YES) return 0 ;;
    *) return 1 ;;
  esac
}

confirm_typed() {
  local expected="$1" prompt="$2"
  # --yes is not enough here: purging data needs an explicit typed word.
  if [ "$FORCE" -eq 1 ]; then
    verbose "forced typed prompt: $prompt"
    return 0
  fi
  if [ ! -t 0 ]; then
    die "Refusing destructive action without a TTY. Use --force only if you are sure."
  fi
  local answer
  printf '%s\nType %s to continue: ' "$prompt" "$expected"
  read -r answer
  [ "$answer" = "$expected" ]
}

run() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '%s[dry-run]%s %s\n' "$C_DIM" "$C_RESET" "$(printf '%q ' "$@")"
    log_file "[dry-run] $(printf '%q ' "$@")"
    return 0
  fi
  verbose "+ $(printf '%q ' "$@")"
  "$@"
}

run_shell() {
  local cmd="$1"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '%s[dry-run]%s %s\n' "$C_DIM" "$C_RESET" "$cmd"
    log_file "[dry-run] $cmd"
    return 0
  fi
  verbose "+ $cmd"
  bash -c "$cmd"
}

write_file() {
  local path="$1" mode="${2:-644}" content="$3"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '%s[dry-run]%s write %s (mode %s)\n' "$C_DIM" "$C_RESET" "$path" "$mode"
    return 0
  fi
  mkdir -p "$(dirname -- "$path")"
  local tmp
  tmp="$(mktemp "${path}.tmp.XXXXXX")"
  printf '%s' "$content" >"$tmp"
  chmod "$mode" "$tmp"
  mv -f "$tmp" "$path"
}

render_template() {
  local src="$1" dest="$2" mode="${3:-644}"
  shift 3
  [ -f "$src" ] || die "Template not found: $src"
  local content pair key val
  content="$(cat "$src")"
  for pair in "$@"; do
    key="${pair%%=*}"
    val="${pair#*=}"
    content="${content//"@@$key@@"/$val}"
  done
  write_file "$dest" "$mode" "$content"$'\n'
}

# ---------------------------------------------------------------------------
# Validation helpers
# ---------------------------------------------------------------------------

is_root() {
  [ "$UID_NUM" -eq 0 ]
}

require_not_root() {
  if is_root; then
    die "Do not run this as root. It is a user-local installer."
  fi
}

require_linux() {
  [ "$(uname -s)" = "Linux" ] || die "This installer supports Linux only."
}

require_cmd() {
  local cmd="$1"
  command -v "$cmd" >/dev/null 2>&1 || die "Required command not found: $cmd"
}

require_systemd_user() {
  command -v systemctl >/dev/null 2>&1 || die "systemctl not found; systemd user services are required."
  if ! systemctl --user show-environment >/dev/null 2>&1; then
    die "systemd user manager is not available for $USER. Log in with a user session or enable lingering."
  fi
}

valid_port() {
  case "$1" in
    ''|*[!0-9]*) return 1 ;;
  esac
  [ "$1" -ge 1 ] && [ "$1" -le 65535 ]
}

valid_address() {
  local addr="$1"
  [ -n "$addr" ] || return 1
  case "$addr" in
    *[[:space:]]*) return 1 ;;
    -*) return 1 ;;
  esac
  # IPv4, or a plain hostname. Avoid accepting URLs and paths.
  if printf '%s' "$addr" | grep -Eq '^[0-9]{1,3}(\.[0-9]{1,3}){3}$'; then
    local o1 o2 o3 o4
    IFS=. read -r o1 o2 o3 o4 <<<"$addr"
    [ "$o1" -le 255 ] && [ "$o2" -le 255 ] && [ "$o3" -le 255 ] && [ "$o4" -le 255 ]
    return
  fi
  printf '%s' "$addr" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9.-]*[A-Za-z0-9]$'
}

valid_version() {
  printf '%s' "$1" | grep -Eq '^[0-9]+(\.[0-9]+){1,3}$'
}

assert_safe_opt_dir() {
  case "$OPT_DIR" in
    "$HOME_DIR"/*) ;;
    *) die "Refusing to operate on OPT_DIR outside HOME: $OPT_DIR" ;;
  esac
  [ "$OPT_DIR" != "$HOME_DIR" ] || die "Refusing to use HOME itself as OPT_DIR."
  case "$OPT_DIR" in
    /|/home|/usr|/opt) die "Refusing unsafe OPT_DIR: $OPT_DIR" ;;
  esac
}

version_gt() {
  local a="$1" b="$2"
  [ "$a" != "$b" ] || return 1
  [ "$(printf '%s\n%s\n' "$a" "$b" | sort -V | tail -n 1)" = "$a" ]
}

normalize_version() {
  local v="${1#v}"
  v="${v#V}"
  printf '%s' "$v"
}
