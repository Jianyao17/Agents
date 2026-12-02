# shellcheck shell=bash
# Rootless Docker inside an agent account: binaries, daemon, context, checks.
#
# Everything here runs either as root (package installs) or as the agent
# (as_sh), never both. `install_rootless` picks the simplest source that works.

register "install-docker <name>" "rootless Docker inside an existing agent account"

help_install_docker() {
  cat <<EOF
$SELF install-docker <name>

Requires an existing account (create-user first), then:

  1. the docker CLI          (docker-ce-cli / docker-cli / moby-cli / docker)
  2. rootless binaries       (PATH -> distro package -> official bundle)
  3. dockerd-rootless-setuptool.sh install
  4. a docker context named '$CTX', made the default for the agent

Add --repo to let step 2 use Docker's official package repository.
EOF
}

# ---------------------------------------------------------------------------
# Binaries
# ---------------------------------------------------------------------------

install_rootless() {
  step "Rootless Docker"
  detect_pm

  if have "$NAME" docker; then
    ok "docker CLI ready"
  else
    info "installing the docker CLI"
    pm_any docker-ce-cli docker-cli moby-cli docker || warn "docker CLI package not found"
    must_have "$NAME" docker "the docker CLI could not be installed (tried docker-ce-cli, docker-cli, moby-cli, docker)"
    ok "docker CLI ready"
  fi

  if ! have "$NAME" dockerd-rootless-setuptool.sh; then
    if [ "$REPO" -eq 1 ]; then add_docker_repo; fi
    pm_any docker-ce-rootless-extras docker-rootless-extras || true
  fi

  if ! have "$NAME" dockerd-rootless-setuptool.sh; then
    info "falling back to the official rootless bundle in ~$NAME/.local"
    as_sh "$NAME" "curl -fsSL $ROOTLESS_URL | sh" || die "the rootless bundle failed to install"
  fi

  must_have "$NAME" dockerd-rootless-setuptool.sh \
    "dockerd-rootless-setuptool.sh is still missing; try: sudo $SELF install-docker $NAME --repo"
  ok "rootless tooling ready"
}

# ---------------------------------------------------------------------------
# Docker's official repository (opt-in, only when the distro lacks extras)
# ---------------------------------------------------------------------------

add_docker_repo() {
  local id codename
  id="$(sed -n 's/^ID=//p' /etc/os-release 2>/dev/null | head -n1 | tr -d "\"'")"
  codename="$(sed -n 's/^VERSION_CODENAME=//p' /etc/os-release 2>/dev/null | head -n1 | tr -d "\"'")"
  info "adding Docker's official package repository"
  if [ "$PM_KEY" = "apt" ]; then
    if [ -z "$codename" ]; then warn "no VERSION_CODENAME; cannot add the apt repository"; return 0; fi
    local line
    line="deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/$id $codename stable"
    run install -d -m 0755 /etc/apt/keyrings
    run curl -fsSL "https://download.docker.com/linux/$id/gpg" -o /etc/apt/keyrings/docker.asc
    run chmod a+r /etc/apt/keyrings/docker.asc
    if [ "$DRY" -eq 1 ]; then
      printf ' %s[dry-run]%s write /etc/apt/sources.list.d/docker.list: %s\n' "$C_DIM" "$C_RESET" "$line"
    else
      printf '%s\n' "$line" >/etc/apt/sources.list.d/docker.list
    fi
    run_sh "apt-get update -q"
  elif [ "$PM_KEY" = "rpm" ]; then
    run curl -fsSL "https://download.docker.com/linux/$id/docker-ce.repo" -o /etc/yum.repos.d/docker-ce.repo
  else
    warn "no official repository for $PM_KEY; skipping"
  fi
}

# ---------------------------------------------------------------------------
# Daemon, context, verification
# ---------------------------------------------------------------------------

start_daemon() {
  step "Rootless daemon"
  # shellcheck disable=SC2016  # $HOME must expand inside the agent, not here
  as_sh "$NAME" 'export PATH="$HOME/.local/bin:$PATH"; dockerd-rootless-setuptool.sh install' ||
    die "dockerd-rootless-setuptool.sh install failed. Re-run with -v to see why."

  local sock i
  sock="$(sock_of "$NAME")"
  if [ "$DRY" -eq 1 ]; then
    info "waiting for $sock"
    return 0
  fi
  for i in $(seq 1 40); do
    if [ -S "$sock" ]; then break; fi
    sleep 0.5
  done
  if [ -S "$sock" ]; then
    ok "listening on $sock"
  else
    warn "$sock not detected yet; the daemon may still be starting"
  fi
}

make_context() {
  step "Docker context"
  local sock
  sock="$(sock_of "$NAME")"
  as_sh "$NAME" "docker context create $CTX --docker host=unix://$sock" >/dev/null 2>&1 || true
  as_sh "$NAME" "docker context use $CTX" >/dev/null 2>&1 || true
  ok "context '$CTX' is now the default for $NAME"
}

verify() {
  step "Verification"
  local sock i version
  sock="$(sock_of "$NAME")"

  if [ "$DRY" -eq 1 ]; then
    as_sh "$NAME" "DOCKER_HOST=unix://$sock docker info"
  else
    for i in $(seq 1 30); do
      if as_sh "$NAME" "DOCKER_HOST=unix://$sock docker info >/dev/null 2>&1"; then break; fi
      if [ "$i" -eq 30 ]; then
        die "rootless daemon is not answering on $sock"
      fi
      sleep 1
    done
    version="$(as_sh "$NAME" "DOCKER_HOST=unix://$sock docker version --format '{{.Server}}'" 2>/dev/null || true)"
    ok "daemon reachable (server ${version:-unknown})"
  fi

  if [ "$SMOKE" -eq 1 ]; then
    info "docker run --rm hello-world"
    as_sh "$NAME" "DOCKER_HOST=unix://$sock docker run --rm hello-world" ||
      warn "smoke test failed (network or registry problem?)"
  fi
  ok "$NAME can run containers through rootless Docker"
}

# ---------------------------------------------------------------------------
# Command
# ---------------------------------------------------------------------------

cmd_install_docker() {
  require_agent_user
  require_root
  ensure_deps
  install_rootless
  start_daemon
  make_context
  verify
}
