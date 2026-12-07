# shellcheck shell=bash
# Agent instructions inside an agent account.
#
# AGENTS.md next to setup.sh is a template: @@AGENT_USER@@ is replaced with the
# account name before it is installed as ~<name>/.agents/AGENTS.md. The user
# creation step calls this automatically, so every agent starts with global
# instructions that name the account they belong to.

register "instructions <name>" "install ~/.agents/AGENTS.md for an agent"

help_instructions() {
  cat <<EOF
$SELF instructions <name>

Render AGENTS.md (next to setup.sh), replace @@AGENT_USER@@ with <name>, and
install the result as:

  ~<name>/.agents/AGENTS.md

The create-user and provision commands do this automatically.
EOF
}

instructions_source() {
  printf '%s/AGENTS.md' "$SCRIPT_DIR"
}

render_agent_instructions() {
  local src="$1" user="$2" line
  while IFS= read -r line || [ -n "$line" ]; do
    printf '%s\n' "${line//@@AGENT_USER@@/$user}"
  done <"$src"
}

install_agent_instructions() {
  local src h gid dst tmp
  src="$(instructions_source)"
  if [ ! -f "$src" ]; then
    warn "No AGENTS.md next to setup.sh; skipping agent instructions."
    return 0
  fi

  h="$(home_of "$NAME")"
  [ -n "$h" ] || h="$HOME_ROOT/$NAME"
  dst="$h/.agents/AGENTS.md"

  if [ "$DRY" -eq 1 ]; then
    info "would install agent instructions for $NAME to $dst"
    return 0
  fi

  gid="$(gid_of "$NAME")"
  run install -d -m 755 -o "$NAME" -g "$gid" "$h/.agents"
  tmp="$h/.agents/.AGENTS.md.$$"
  render_agent_instructions "$src" "$NAME" >"$tmp"
  run install -m 644 -o "$NAME" -g "$gid" "$tmp" "$dst"
  rm -f "$tmp"
  ok "agent instructions installed for $NAME at $dst"
}

cmd_instructions() {
  require_agent_user
  require_root
  step "Agent instructions"
  install_agent_instructions
}
