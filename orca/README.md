# Orca headless setup

Modular Bash installer and manager for a fully headless Orca server on Linux.
Everything stays under `$HOME`: no `sudo`, no system-wide packages, no AppImage,
and no TUI dependencies beyond Bash and coreutils.

## Requirements

- Linux with a systemd user manager
- Bash, `curl` or `wget`, `tar`, `sha256sum`
- An existing shell `PATH` that includes `~/.local/bin`
- Optional: `tailscale` for tailnet access

## Install

```sh
./setup.sh install --network lan
```

The installer prints an environment/plan table, asks for confirmation, then:

1. Downloads `orca-server-linux-<arch>.tar.gz` from GitHub Releases.
2. Verifies the published SHA-256 checksum.
3. Installs the release under `~/.local/opt/orca/releases/<version>`.
4. Atomically switches the `current` symlink.
5. Writes config, then installs management scripts, libraries, templates, and the systemd user service, and copies agent instructions to `~/.agents/AGENTS.md`.
6. Starts Orca and checks that the runtime is reachable.

Useful variants:

```sh
./setup.sh install --network tailscale
./setup.sh install --version 1.4.284 --port 6768
./setup.sh install --dry-run --yes
```

## Commands

| Command | Purpose |
| --- | --- |
| `install` | Install or reinstall the headless server |
| `update` | Check for and apply updates |
| `rollback` | Return to the previous release |
| `start` / `stop` / `restart` | Control the service without reinstalling |
| `status` | Show version, service, network, and timer state |
| `doctor` | Check the install; `--fix` applies safe repairs |
| `network` | Show or switch LAN, Tailscale, or manual address |
| `pair` | Pair a desktop client or phone |
| `auto-update` | Enable, disable, or show the update timer |
| `backup` / `restore` | Save or restore config and units |
| `logs` | Read the service journal |
| `config` | Show or edit `install.conf` |
| `cleanup` | Remove old releases and downloads |
| `self-update` | Refresh management scripts, libraries, and templates |
| `uninstall` | Remove binaries; keeps data unless `--purge` |

After installation the same commands are available as `orca-server` (and
`orca-setup`), with `orca-update` as a thin wrapper.

## Interactive menu

Run without arguments in a terminal:

```sh
./setup.sh
```

The menu is drawn immediately; the latest release is fetched in the background
and shown with a small loading bar. It uses only Bash and coreutils, so there is
no `dialog`, `whiptail`, or ncurses dependency.

- `Up`/`Down` (or `k`/`j`) move, `Enter` selects.
- `1`–`9` jump to an action, `u` opens uninstall.
- `0`, `q`, or `Esc` quits; `Ctrl+C` also exits cleanly and restores the
  terminal.
- Submenus for auto-update, network, pairing, backup, logs, and uninstall use
  the same keys; `0` goes back, `Esc` exits.
- After an action, `Enter` (or any key) returns to the menu and `Esc` exits.
- The layout adapts to terminal height (full, compact, or minimal), and the
  menu uses the alternate screen so it does not scroll or pollute scrollback.
- Colors are enabled only on a TTY: cyan titles, dim borders, green/red state,
  and a reverse-video bar for the selected row. `--no-color` or `NO_COLOR`
  disables them.

Long operations such as version checks show the same loading bar outside the
menu. Set `--json`, redirect stderr, or use `TERM=dumb` to disable animation.

## Repository layout

The code is split into small modules; `setup.sh` is only the entrypoint.

```text
orca/
├── setup.sh           # globals, module loading, CLI dispatch
├── lib/
│   ├── common.sh           # output, logging, prompts, validation, templates
│   ├── ui.sh               # boxes, key-driven menus, prompts, loading bars
│   ├── config.sh           # install.conf, serve.env, drop-in, update units
│   ├── release.sh          # GitHub releases, download, checksum, switching
│   ├── service.sh          # systemd lifecycle, health check, management files
│   ├── install.sh          # install transaction and summary
│   ├── update.sh           # update, rollback, quiet window, auto-update
│   ├── manage.sh           # status, service control, doctor, logs, network, pair
│   ├── backup.sh           # backup, restore, config, cleanup, self-update, uninstall
│   ├── help.sh             # usage and per-command help
│   └── menu.sh             # interactive menu and submenus
├── templates/
│   ├── install.conf        # installer state template
│   ├── serve.env           # runtime environment template
│   ├── orca-update.sh      # orca-update wrapper template
│   └── systemd/
│       ├── 10-env.conf
│       ├── orca-update.service
│       └── orca-update.timer
└── README.md
```

When run from this folder, the entrypoint loads `lib/` and `templates/`
directly. `install` and `self-update` copy both next to the installed commands,
so the installed tool does not depend on this repository.

## How it works

The installer downloads the official headless server tarball and keeps
versioned releases:

```text
~/.local/opt/orca/
├── current -> releases/1.4.284
├── releases/
└── downloads/
```

The systemd unit is generated by the official CLI, not written by hand:

```sh
PATH="$HOME/.local/bin:$PATH" orca-ide serve service install \
  --port 6768 --pairing-address 192.168.1.5
```

Because `orca-ide` in `~/.local/bin` points at `current/bin/orca-ide`, switching
the `current` symlink is enough to change versions.

## Directory layout

```text
~/.local/bin/
├── orca-ide -> ~/.local/opt/orca/current/bin/orca-ide
├── orca-server             # copy of setup.sh
├── orca-update             # wrapper: orca-server update "$@"
└── orca-setup              # copy of setup.sh

~/.local/lib/orca/
├── lib/                    # installed modules
└── templates/              # installed templates

~/.config/orca/
├── install.conf            # installer state, mode 600
└── serve.env               # runtime environment, mode 600

~/.config/systemd/user/
├── orca-serve.service      # generated by orca-ide
├── orca-serve.service.d/10-env.conf
├── orca-update.service
└── orca-update.timer

~/.local/state/orca/
├── update.lock
├── update.log
├── last-update.json
└── backups/
```

`orca-server` and `orca-setup` are copies, not symlinks. The installed modules
and templates live in `~/.local/lib/orca`, so the tools keep working if the
repository is moved or removed.

## Auto-update

```sh
orca-server auto-update on
orca-server auto-update status
```

The timer checks every six hours (`03,09,15,21`) on the stable channel. Updates
are only applied inside the quiet window `03:00-05:00`; checks outside that
window record a pending update without restarting Orca.

Each update verifies the checksum, switches the symlink atomically, restarts the
service, runs a health check, and rolls back automatically if the new release
does not become reachable.

## Network and Tailscale

`network use` stores all candidates, so switching does not reinstall anything:

```sh
orca-server network status
orca-server network use lan
orca-server network use tailscale
orca-server network use 192.168.1.5
orca-server network apply
```

When Tailscale is installed, the script reads `tailscale ip -4`. If it is not
installed, LAN stays active and the script prints a short note. Tailscale itself
is not installed or configured by this tool.

## Uninstall

```sh
orca-server uninstall
```

This stops the service and removes binaries, releases, and management commands.
`~/.config/orca` and `~/.local/state/orca` are preserved by default.

```sh
orca-server uninstall --purge
```

`--purge` also deletes user data and asks you to type `PURGE` first. For
non-interactive use, `--purge --force` is the explicit opt-in.

## Notes

- `/opt/orca` and its AppImage are never modified.
- Pairing links are treated like passwords and are not written to logs.
- `--grant-desktop-control` is off unless explicitly requested.
- Use `--dry-run` on any command to preview actions.
- The repository copy is not active until you run `install`.
