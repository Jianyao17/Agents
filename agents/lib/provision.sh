# shellcheck shell=bash
# The full pipeline: this is what a fresh machine needs, in order.
#
# It only orchestrates — the actual work lives in lib/user.sh and lib/docker.sh.

register "provision <name>" "user + subuid + dependencies + rootless Docker + context"

help_provision() {
  cat <<EOF
$SELF provision <name> [--smoke] [--repo]

1. create the agent user (home $HOME_ROOT/<name>, shell $DEF_SHELL)
2. create the standard workspace (projects, experiments, worktrees)
3. allocate a 65536 block in /etc/subuid and /etc/subgid
4. enable lingering and create /run/user/<uid>
5. install host dependencies (newuidmap, iptables, slirp4netns, ...)
6. install rootless Docker inside the account
7. start the daemon, create the docker context, make it the default
8. verify the daemon answers

Idempotent: re-running reuses the user and installs only what is missing.
EOF
}

print_plan() {
  step "Plan"
  kv "agent" "$NAME"
  kv "home" "$(if exists "$NAME"; then home_of "$NAME"; else echo "$HOME_ROOT/$NAME"; fi)"
  kv "docker context" "$CTX"
  kv "package manager" "$PM"
}

cmd_provision() {
  require_name
  require_root
  detect_pm

  print_plan
  confirm "Proceed?" || die "Aborted."

  create_agent_user
  create_workspace
  ensure_deps
  install_rootless
  start_daemon
  make_context
  verify

  step "Summary"
  local h
  h="$(home_of "$NAME")"
  kv "agent" "$NAME"
  kv "home" "${h:-$HOME_ROOT/$NAME (dry-run)}"
  kv "socket" "$(sock_of "$NAME")"
  kv "context" "$CTX"
  say ""
  info "use it: sudo -u $NAME docker ps"
  info "inspect: ./$SELF status $NAME"
}
