# shellcheck shell=bash
# Workspace layout inside an agent account.
#
# Mirrors the directories named in the global agent instructions: repositories
# in projects/, disposable work in experiments/, and isolated Git checkouts in
# worktrees/ (grouped by project). Creating them up front means every agent
# starts with the same structure and the rules in AGENTS.md have somewhere to
# point.

register "workspace <name>" "create the standard projects/experiments/worktrees layout"

WORKSPACE_DIRS="projects experiments worktrees"

help_workspace() {
  cat <<EOF
$SELF workspace <name>

Create the standard workspace inside the agent's home:

  ~/projects      project repositories and source code
  ~/experiments   temporary experiments, prototypes, and disposable tests
  ~/worktrees     isolated Git worktrees, grouped by project

Existing directories are kept; ownership and mode are corrected so the agent
can write to them. The provision command calls this automatically.
EOF
}

workspace_home() {
  local h
  h="$(home_of "$NAME")"
  [ -n "$h" ] || h="$HOME_ROOT/$NAME"
  printf '%s' "$h"
}

create_workspace() {
  local h d gid
  h="$(workspace_home)"
  gid="$(gid_of "$NAME")"
  step "Workspace"
  for d in $WORKSPACE_DIRS; do
    if [ -n "$gid" ]; then
      run install -d -m 775 -o "$NAME" -g "$gid" "$h/$d"
    else
      # Dry-run for an account that does not exist yet: no uid/gid to use.
      run install -d -m 775 "$h/$d"
    fi
  done
  if [ "$DRY" -eq 1 ]; then
    info "would create the workspace layout in $h"
  else
    ok "workspace layout ready in $h"
  fi
}

cmd_workspace() {
  require_agent_user
  require_root
  create_workspace
}
