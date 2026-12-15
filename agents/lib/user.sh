# shellcheck shell=bash
# Agent accounts: create, inspect, remove — plus the registry of agents.
#
# Module pattern: a register line for the help text, a cmd_<name> function for
# the command, and any helpers it needs. Everything the core offers (output,
# run(), as_sh(), pm_try(), require_root(), ...) is already in scope here.

register "create-user <name>" "create the agent account (subuid, linger, registry)"
register "status [name]" "show provisioned agents and their docker state"
register "remove <name>" "stop Docker + lingering, revoke keys (--purge deletes the account)"

# ---------------------------------------------------------------------------
# Registry: one line per agent, so `status` and `remove` know what exists
# ---------------------------------------------------------------------------

registry_add() {
  if [ "$DRY" -eq 1 ]; then
    printf ' %s[dry-run]%s register %s in %s\n' "$C_DIM" "$C_RESET" "$NAME" "$REGISTRY"
    return 0
  fi
  mkdir -p "$STATE_DIR"
  chmod 755 "$STATE_DIR"
  local tmp
  tmp="$(mktemp "$REGISTRY.tmp.XXXXXX" 2>/dev/null || mktemp)"
  if [ -r "$REGISTRY" ]; then
    awk -F'\t' -v n="$NAME" '$1 != n' "$REGISTRY" >"$tmp"
  fi
  printf '%s\t%s\t%s\t%s\n' "$NAME" "$(uid_of "$NAME")" "$(home_of "$NAME")" "$(date -u +%Y-%m-%d)" >>"$tmp"
  chmod 644 "$tmp"
  mv -f "$tmp" "$REGISTRY"
}

registry_del() {
  if [ "$DRY" -eq 1 ]; then
    printf ' %s[dry-run]%s unregister %s\n' "$C_DIM" "$C_RESET" "$NAME"
    return 0
  fi
  [ -r "$REGISTRY" ] || return 0
  local tmp
  tmp="$(mktemp "$REGISTRY.tmp.XXXXXX" 2>/dev/null || mktemp)"
  awk -F'\t' -v n="$NAME" '$1 != n' "$REGISTRY" >"$tmp"
  chmod 644 "$tmp"
  mv -f "$tmp" "$REGISTRY"
}

registry_list() {
  cut -f1 "$REGISTRY" 2>/dev/null || true
}

# ---------------------------------------------------------------------------
# Create
# ---------------------------------------------------------------------------

subuid() {
  local u="$1" max start
  if grep -q "^$u:" /etc/subuid 2>/dev/null; then
    ok "subuid: $(grep "^$u:" /etc/subuid | cut -d: -f2-)"
    return 0
  fi
  max="$(awk -F: '{ e = $2 + $3; if (e > m) m = e } END { print m + 0 }' /etc/subuid 2>/dev/null || echo 0)"
  if [ -z "$max" ] || [ "$max" -lt 65536 ]; then max=65536; fi
  start=$(( (max + 65535) / 65536 * 65536 ))

  if [ "$DRY" -eq 1 ]; then
    printf ' %s[dry-run]%s append %s:%s:65536 to /etc/subuid and /etc/subgid\n' "$C_DIM" "$C_RESET" "$u" "$start"
    return 0
  fi
  touch /etc/subuid /etc/subgid
  chmod 644 /etc/subuid /etc/subgid
  printf '%s:%s:65536\n' "$u" "$start" >>/etc/subuid
  printf '%s:%s:65536\n' "$u" "$start" >>/etc/subgid
  ok "subuid/subgid $u:$start:65536"
}

create_agent_user() {
  step "Agent user"
  if exists "$NAME"; then
    info "$NAME already exists at $(home_of "$NAME"); reusing it"
    if [ "$(getent passwd "$NAME" | cut -d: -f7)" = "/usr/sbin/nologin" ]; then
      run usermod -s "$DEF_SHELL" "$NAME"
    fi
  else
    kv "user" "$NAME"
    kv "home" "$HOME_ROOT/$NAME"
    kv "shell" "$DEF_SHELL"
    run useradd --create-home --user-group --shell "$DEF_SHELL" --comment "Agent $NAME" "$NAME" ||
      die "could not create user $NAME"
    ok "created $NAME"
  fi

  subuid "$NAME"

  if [ -z "$(uid_of "$NAME")" ]; then
    # Dry-run: the account does not exist yet, so only print the rest.
    if [ "$DRY" -eq 0 ]; then die "user $NAME disappeared mid-run"; fi
    run loginctl enable-linger "$NAME"
  else
    run install -d -m 700 -o "$NAME" -g "$(gid_of "$NAME")" "/run/user/$(uid_of "$NAME")"
    run loginctl enable-linger "$NAME" || warn "could not enable lingering"
    ok "lingering enabled (daemon survives logout)"
  fi

  # AGENTS.md belongs to the account, so it is installed here with the name
  # substituted in. Re-running create-user refreshes it.
  install_agent_instructions
  registry_add
}

# ---------------------------------------------------------------------------
# Commands
# ---------------------------------------------------------------------------

cmd_create_user() {
  require_name
  require_root
  confirm "Create the agent user $NAME?" || die "Aborted."
  create_agent_user
  info "next: sudo $SELF provision $NAME"
}

cmd_status() {
  local -a names=()
  if [ -n "${ARGS[0]-}" ]; then
    names=("${ARGS[0]}")
  else
    mapfile -t names < <(registry_list)
  fi
  if [ "${#names[@]}" -eq 0 ]; then
    warn "no agents yet — run: sudo $SELF provision <name>"
    return 0
  fi

  step "Agents"
  local n state
  for n in "${names[@]}"; do
    printf '\n   %s%s%s\n' "$C_CYAN" "$n" "$C_RESET"
    if ! exists "$n"; then
      warn "user does not exist (stale registry entry?)"
      continue
    fi
    kv "uid/home" "$(uid_of "$n")  $(home_of "$n")"
    kv "subuid" "$(grep "^$n:" /etc/subuid 2>/dev/null | cut -d: -f2- || true)"
    if [ "$(id -u)" -eq 0 ]; then
      state="$(as_sh "$n" 'systemctl --user is-active docker.service' 2>/dev/null || true)"
      kv "daemon" "${state:-unknown}"
      kv "context" "$CTX"
    else
      kv "daemon" "run with sudo for live state"
    fi
  done
}

# Stop the agent's rootless daemon (used by remove).
stop_docker() {
  local cmd='systemctl --user disable --now docker.socket docker.service'
  if [ "$DRY" -eq 1 ]; then
    as_sh "$1" "$cmd"
  else
    as_sh "$1" "$cmd" >/dev/null 2>&1 || true
  fi
}

cmd_remove() {
  require_name
  require_root

  step "Remove $NAME"
  if ! exists "$NAME"; then
    warn "$NAME does not exist; only its registry entry is cleaned up"
    registry_del
    forget_repo_keys "$NAME"
    return 0
  fi

  if [ "$PURGE" -eq 1 ]; then
    confirm_typed "This deletes $NAME and everything in $(home_of "$NAME")." "REMOVE"
  fi

  # A stopped or deleted account must not keep the access this repo granted it.
  # Only recorded keys are dropped, so anything added by hand survives. This
  # runs after the confirmation above: an aborted purge must not strip access.
  revoke_managed_keys "$NAME"

  if [ "$PURGE" -eq 1 ]; then
    stop_docker "$NAME"
    run loginctl disable-linger "$NAME" || true
    if [ "$DRY" -eq 1 ]; then
      run userdel -r "$NAME"
    else
      if command -v loginctl >/dev/null 2>&1; then
        loginctl terminate-user "$NAME" >/dev/null 2>&1 || true
      fi
      run userdel -r "$NAME" || die "could not remove $NAME; stop its running processes and retry"
      ok "removed $NAME and its home"
    fi
  else
    stop_docker "$NAME"
    run loginctl disable-linger "$NAME" || true
    if [ "$DRY" -eq 0 ]; then
      ok "stopped for $NAME (account kept; use --purge to delete it)"
    fi
  fi
  registry_del
}
