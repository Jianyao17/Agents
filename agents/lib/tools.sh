# shellcheck shell=bash
# Example extension: tools for an agent account.
#
# Copy this file (lib/mything.sh), give it a register line and a cmd_<name>
# function, add one `source` line in setup.sh, and the command exists.
# Everything from the core is in scope: run(), as_sh(), pm_try(), die(), ok()...

register "tools <name> [package...]" "install packages for an agent, or list what it can run"

COMMON_TOOLS="git curl wget jq make gcc python3 node npm cargo go vim htop tmux"

help_tools() {
  cat <<EOF
$SELF tools <name>              list the common tools visible to the agent
$SELF tools <name> <package>... install packages with the host package manager

Installing something the agent builds itself (npm -g, pip --user, cargo) is
done as the agent instead:

  sudo -u <name> npm install -g <pkg>
EOF
}

# Probing as the agent needs root; without sudo the host PATH is the same
# list of directories the agent gets, so it is a fair preview.
tool_visible() {
  if [ "$(id -u)" -eq 0 ]; then
    as_sh "$NAME" "command -v $1" >/dev/null 2>&1
  else
    command -v "$1" >/dev/null 2>&1
  fi
}

report_tools() {
  step "Tools visible to $NAME"
  if [ "$DRY" -eq 1 ]; then
    info "listing would run as $NAME (dry-run)"
    return 0
  fi
  local t
  for t in $COMMON_TOOLS; do
    if tool_visible "$t"; then
      printf ' %s%s%s %s\n' "$C_GREEN" "$SYM_OK" "$C_RESET" "$t"
    else
      printf ' %s%s%s %s\n' "$C_DIM" "-" "$C_RESET" "$t"
    fi
  done
  info "install more: sudo $SELF tools $NAME <package>"
}

cmd_tools() {
  require_name
  if ! exists "$NAME"; then
    die "User '$NAME' does not exist. Create it first: sudo $SELF create-user $NAME"
  fi

  if [ "${#ARGS[@]}" -le 1 ]; then
    report_tools
    return 0
  fi

  require_root
  detect_pm
  step "Installing tools for $NAME"
  local p
  for p in "${ARGS[@]:1}"; do
    if pm_try "$p"; then
      ok "$p"
    else
      warn "$p is not available on this distro"
    fi
  done
  report_tools
}
