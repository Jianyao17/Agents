# shellcheck shell=bash
# Version, usage, and per-command help text.
# ---------------------------------------------------------------------------
# Help and version
# ---------------------------------------------------------------------------

cmd_version() {
  load_config
  local installed
  installed="$(installed_version 2>/dev/null || echo "not installed")"
  say "orca-server $SCRIPT_VERSION"
  say "installed Orca: $installed"
}

usage() {
  cat <<'EOF'
Orca headless setup and manager (Linux)

Usage:
  setup-orca.sh [command] [options]

Commands:
  install        Install or reinstall the headless Orca server
  update         Check for and apply updates
  rollback       Switch back to the previous release
  start          Start the Orca service
  stop           Stop the Orca service
  restart        Restart the Orca service
  status         Show version, service, network, and timer state
  doctor         Check the installation; --fix applies safe repairs
  network        Show or switch LAN/Tailscale/manual address
  pair           Pair a desktop client or phone
  auto-update    Enable, disable, or show the update timer
  backup         Back up config and systemd units
  restore        Restore a backup archive
  logs           Show journal logs
  config         Show or edit install.conf
  cleanup        Remove old releases and downloads
  self-update    Update the management script from a source file
  uninstall      Remove Orca; keeps data unless --purge
  version        Show script and installed version
  help           Show this help

Global options:
  --dry-run      Print actions without changing anything
  -y, --yes      Accept defaults and skip prompts
  --verbose      Show commands as they run
  --no-color     Disable ANSI colors
  --json         JSON output where supported

Examples:
  ./setup-orca.sh install --network lan --port 6768
  ./setup-orca.sh install --network tailscale
  ./setup-orca.sh update --check
  ./setup-orca.sh update --auto
  ./setup-orca.sh network use tailscale
  ./setup-orca.sh pair --mobile
  ./setup-orca.sh status --json
  ./setup-orca.sh uninstall --purge

No sudo. Everything is installed under $HOME.
EOF
}

help_install() {
  cat <<'EOF'
orca-server install [options]

  --version X.Y.Z     Install a specific version (default: latest stable)
  --port N            Port for the Orca server (default: 6768)
  --network MODE      lan | tailscale | manual (default: lan)
  --address ADDR      Explicit pairing address; implies --network manual
  --auto-update on|off
  --force             Reinstall even if the same version is active
EOF
}

help_update() {
  cat <<'EOF'
orca-server update [options]

  --check             Only check; do not download or restart
  --to X.Y.Z          Target a specific version
  --auto              Timer mode: apply only in the quiet window
  --force-window      Apply now even outside the quiet window
EOF
}

help_doctor() {
  cat <<'EOF'
orca-server doctor [--fix]

Checks systemd, linger, binary, symlink, service, port, permissions,
stale lock, PATH, and common CLIs. --fix repairs safe issues only.
EOF
}

help_network() {
  cat <<'EOF'
orca-server network status
orca-server network detect
orca-server network use lan|tailscale|<address> [--no-apply]
orca-server network apply
EOF
}

help_pair() {
  cat <<'EOF'
orca-server pair [options]

  --mobile                 Print a phone QR/link
  --relay                  Use Orca relay (host must be signed in)
  --rotate                 Replace an unused pairing offer
  --grant-desktop-control  Allow desktop control for another Orca
  --address ADDR           Override the configured address
EOF
}

help_auto_update() {
  cat <<'EOF'
orca-server auto-update on|off|status
EOF
}

help_backup() {
  cat <<'EOF'
orca-server backup [--out FILE] [--include-data]

Default backup contains install.conf, serve.env, and systemd units.
--include-data also copies ~/.config/orca (stop Orca first).
EOF
}

help_config() {
  cat <<'EOF'
orca-server config [--edit] [--apply]

  --edit    Open install.conf in $EDITOR and validate it
  --apply   Regenerate the service and restart Orca
EOF
}

help_self_update() {
  cat <<'EOF'
orca-server self-update [--from PATH]

Copies a syntax-checked setup-orca.sh plus its lib/ and templates/ to
~/.local/bin and ~/.local/lib/orca.
EOF
}

help_uninstall() {
  cat <<'EOF'
orca-server uninstall [--purge] [--force]

Default keeps ~/.config/orca and ~/.local/state/orca.
--purge asks you to type PURGE, then removes user data.
--force is the explicit non-interactive opt-in for --purge.
EOF
}
