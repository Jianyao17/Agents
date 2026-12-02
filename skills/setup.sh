#!/usr/bin/env bash
#
# Skills manager: install, update, and remove skills from this repository
# into a user-level skills directory (default: ~/.agents/skills).
#
#   ./setup.sh install                 install every skill in this folder
#   ./setup.sh install explore         install one skill
#   ./setup.sh update                  refresh installed skills from this folder
#   ./setup.sh update --all            update installed skills, install missing
#   ./setup.sh remove explore          remove one skill
#   ./setup.sh remove --all --yes      remove every skill owned by this folder
#   ./setup.sh list                    show install status
#
# Portable by design: Bash 3.2+, Linux, macOS, WSL, and Git Bash. No sudo,
# no package manager, no dependencies beyond coreutils and bash.
#
# Local changes inside the target directory are overwritten by install/update.

set -euo pipefail

VERSION="1.0.0"
PROG="$(basename "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"

SOURCE_DIR="${SKILLS_SOURCE:-$SCRIPT_DIR}"
TARGET_DIR="${SKILLS_TARGET:-${HOME:-}/.agents/skills}"

CMD=""
ASSUME_YES=0
DRY_RUN=0
ALL=0
FAILED=0
NAMES=()
SELECTED=()
TMP_PATH=""

# ---------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RESET=$'\033[0m'
  C_BOLD=$'\033[1m'
  C_DIM=$'\033[2m'
  C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_CYAN=$'\033[36m'
else
  C_RESET="" C_BOLD="" C_DIM="" C_RED="" C_GREEN="" C_YELLOW="" C_CYAN=""
fi

say()  { printf '%s\n' "$*"; }
info() { printf ' %s->%s %s\n' "$C_CYAN" "$C_RESET" "$*"; }
ok()   { printf ' %sok%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf ' %swarn%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
err()  { printf ' %sfail%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
die()  { err "$*"; exit 1; }

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

cleanup() {
  if [ -n "$TMP_PATH" ] && [ -e "$TMP_PATH" ]; then
    rm -rf -- "$TMP_PATH"
  fi
}
trap cleanup EXIT INT TERM

usage() {
  cat <<EOF
${C_BOLD}${PROG} ${VERSION}${C_RESET} - manage skills in ${TARGET_DIR}

${C_BOLD}USAGE${C_RESET}
  $PROG <command> [options] [skill...]

${C_BOLD}COMMANDS${C_RESET}
  install [skill...]   Copy skills from this repository (all by default)
  update  [skill...]   Refresh installed skills (use --all to add missing)
  remove  [skill...]   Remove installed skills (all owned by this repo by default)
  list                 Show every skill and whether it is installed
  help                 Show this help

${C_BOLD}OPTIONS${C_RESET}
  -t, --target DIR     Destination directory (default: ~/.agents/skills)
  -s, --source DIR     Source directory (default: this script's folder)
  -a, --all            For update: also install skills that are missing
  -y, --yes            Do not ask for confirmation (needed for non-interactive remove)
  -n, --dry-run        Print what would happen without changing anything
  -h, --help           Show this help
  -v, --version        Show the version

${C_BOLD}EXAMPLES${C_RESET}
  $PROG install
  $PROG install explore
  $PROG update --all
  $PROG remove commit-message
  $PROG list --target ~/.agents/skills
EOF
}

all_skills() {
  local d name
  for d in "$SOURCE_DIR"/*/; do
    [ -d "$d" ] || continue
    [ -f "${d}SKILL.md" ] || continue
    name="$(basename "$d")"
    printf '%s\n' "$name"
  done | LC_ALL=C sort
}

valid_name() {
  case "$1" in
    ""|.|..|*/*|*\\*) return 1 ;;
    -*) return 1 ;;
  esac
  return 0
}

expand_tilde() {
  case "$1" in
    "~") printf '%s\n' "$HOME" ;;
    "~/"*) printf '%s\n' "$HOME/${1#\~/}" ;;
    *) printf '%s\n' "$1" ;;
  esac
}

copy_skill() {
  local name="$1"
  local src="$SOURCE_DIR/$name"
  local dst="$TARGET_DIR/$name"

  if [ "$DRY_RUN" -eq 1 ]; then
    info "would copy $src -> $dst"
    return 0
  fi

  mkdir -p -- "$TARGET_DIR"
  TMP_PATH="$TARGET_DIR/.${name}.tmp.$$"
  rm -rf -- "$TMP_PATH"
  cp -R -- "$src" "$TMP_PATH"
  rm -rf -- "$dst"
  mv -- "$TMP_PATH" "$dst"
  TMP_PATH=""
}

confirm_remove() {
  local count="$1" answer=""
  if [ "$DRY_RUN" -eq 1 ] || [ "$ASSUME_YES" -eq 1 ]; then
    return 0
  fi
  if [ ! -t 0 ]; then
    die "refusing to remove without --yes (non-interactive input)"
  fi
  printf 'Remove %s skill(s) from %s? [y/N] ' "$count" "$TARGET_DIR"
  read -r answer || answer=""
  case "$answer" in
    y|Y|yes|YES) return 0 ;;
    *) say "Aborted."; exit 0 ;;
  esac
}

select_skills() {
  local name
  SELECTED=()
  if [ "${#NAMES[@]}" -gt 0 ]; then
    for name in "${NAMES[@]}"; do
      SELECTED+=("$name")
    done
  else
    while IFS= read -r name; do
      [ -n "$name" ] && SELECTED+=("$name")
    done < <(all_skills)
  fi
}

# ---------------------------------------------------------------------------
# Commands
# ---------------------------------------------------------------------------

cmd_install() {
  local name src dst existed
  select_skills
  if [ "${#SELECTED[@]}" -eq 0 ]; then
    die "no skills found in $SOURCE_DIR"
  fi

  for name in "${SELECTED[@]}"; do
    if ! valid_name "$name"; then
      err "invalid skill name: $name"
      FAILED=1
      continue
    fi
    src="$SOURCE_DIR/$name"
    dst="$TARGET_DIR/$name"
    if [ ! -f "$src/SKILL.md" ]; then
      err "skill not found in repository: $name"
      FAILED=1
      continue
    fi
    existed=0
    [ -d "$dst" ] && existed=1
    copy_skill "$name"
    if [ "$DRY_RUN" -eq 0 ]; then
      if [ "$existed" -eq 1 ]; then
        ok "updated $name"
      else
        ok "installed $name"
      fi
    fi
  done
}

cmd_update() {
  local name src dst existed
  select_skills
  if [ "${#SELECTED[@]}" -eq 0 ]; then
    die "no skills found in $SOURCE_DIR"
  fi

  for name in "${SELECTED[@]}"; do
    if ! valid_name "$name"; then
      err "invalid skill name: $name"
      FAILED=1
      continue
    fi
    src="$SOURCE_DIR/$name"
    dst="$TARGET_DIR/$name"
    if [ ! -f "$src/SKILL.md" ]; then
      err "skill not found in repository: $name"
      FAILED=1
      continue
    fi
    if [ ! -d "$dst" ] && [ "$ALL" -eq 0 ]; then
      err "not installed: $name (use install or update --all)"
      FAILED=1
      continue
    fi
    existed=0
    [ -d "$dst" ] && existed=1
    copy_skill "$name"
    if [ "$DRY_RUN" -eq 0 ]; then
      if [ "$existed" -eq 1 ]; then
        ok "updated $name"
      else
        ok "installed $name"
      fi
    fi
  done
}

cmd_remove() {
  local name src dst removed=0
  select_skills
  if [ "${#SELECTED[@]}" -eq 0 ]; then
    die "no skills found in $SOURCE_DIR"
  fi

  for name in "${SELECTED[@]}"; do
    if ! valid_name "$name"; then
      err "invalid skill name: $name"
      FAILED=1
      continue
    fi
    src="$SOURCE_DIR/$name"
    dst="$TARGET_DIR/$name"
    if [ ! -f "$src/SKILL.md" ]; then
      err "skill not found in repository: $name"
      FAILED=1
      continue
    fi
    if [ ! -d "$dst" ]; then
      if [ "${#NAMES[@]}" -gt 0 ]; then
        info "not installed: $name"
      fi
      continue
    fi
    removed=$((removed + 1))
  done

  if [ "$removed" -eq 0 ]; then
    info "nothing to remove in $TARGET_DIR"
    return 0
  fi

  confirm_remove "$removed"

  for name in "${SELECTED[@]}"; do
    src="$SOURCE_DIR/$name"
    dst="$TARGET_DIR/$name"
    [ -f "$src/SKILL.md" ] || continue
    [ -d "$dst" ] || continue
    if [ "$DRY_RUN" -eq 1 ]; then
      info "would remove $dst"
    else
      rm -rf -- "$dst"
      ok "removed $name"
    fi
  done
}

cmd_list() {
  local name src dst status
  say "${C_BOLD}Source${C_RESET} $SOURCE_DIR"
  say "${C_BOLD}Target${C_RESET} $TARGET_DIR"
  say ""
  printf '%-24s %s\n' "SKILL" "STATUS"
  printf '%-24s %s\n' "-----" "------"
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    src="$SOURCE_DIR/$name"
    dst="$TARGET_DIR/$name"
    if [ ! -d "$dst" ]; then
      status="not installed"
    elif command -v diff >/dev/null 2>&1 && ! diff -r -q "$src" "$dst" >/dev/null 2>&1; then
      status="installed (local changes)"
    else
      status="installed"
    fi
    printf '%-24s %s\n' "$name" "$status"
  done < <(all_skills)
}

# ---------------------------------------------------------------------------
# Arguments
# ---------------------------------------------------------------------------

while [ $# -gt 0 ]; do
  case "$1" in
    install|update|remove|list)
      if [ -n "$CMD" ]; then
        die "unexpected argument: $1"
      fi
      CMD="$1"
      ;;
    help|-h|--help)
      usage
      exit 0
      ;;
    -v|--version)
      say "$PROG $VERSION"
      exit 0
      ;;
    -y|--yes) ASSUME_YES=1 ;;
    -n|--dry-run) DRY_RUN=1 ;;
    -a|--all) ALL=1 ;;
    -t|--target)
      shift
      [ $# -gt 0 ] || die "option --target needs a directory"
      TARGET_DIR="$1"
      ;;
    -s|--source)
      shift
      [ $# -gt 0 ] || die "option --source needs a directory"
      SOURCE_DIR="$1"
      ;;
    --)
      shift
      while [ $# -gt 0 ]; do
        NAMES+=("$1")
        shift
      done
      break
      ;;
    -*)
      die "unknown option: $1 (try --help)"
      ;;
    *)
      if [ -z "$CMD" ]; then
        die "unknown command: $1 (try --help)"
      fi
      NAMES+=("$1")
      ;;
  esac
  shift
done

[ -n "$CMD" ] || { usage; exit 1; }
[ -n "${HOME:-}" ] || die "HOME is not set; pass --target explicitly"

TARGET_DIR="$(expand_tilde "$TARGET_DIR")"
SOURCE_DIR="$(expand_tilde "$SOURCE_DIR")"

[ -n "$TARGET_DIR" ] || die "target directory is empty"
case "$TARGET_DIR" in
  "/"|"$HOME"|"$HOME/") die "refusing to use unsafe target: $TARGET_DIR" ;;
esac

[ -d "$SOURCE_DIR" ] || die "source directory does not exist: $SOURCE_DIR"
SOURCE_DIR="$(cd -- "$SOURCE_DIR" && pwd -P)"

if [ -z "$(all_skills)" ]; then
  die "no skills found in $SOURCE_DIR (expected <name>/SKILL.md)"
fi

case "$CMD" in
  install) cmd_install ;;
  update)  cmd_update ;;
  remove)  cmd_remove ;;
  list)    cmd_list ;;
esac

[ "$FAILED" -eq 0 ] || exit 1
