# Agents

Setup scripts for a Linux server that runs AI agents as separate accounts, and
for reaching that server from another machine.


| Folder                        | What it does                                                            | Runs as                  |
| ----------------------------- | ----------------------------------------------------------------------- | ------------------------ |
| [`agents/`](agents/README.md) | one Linux account per agent: home, workspace, rootless Docker, SSH keys | root (`sudo`)            |
| [`orca/`](orca/README.md)     | headless Orca server, entirely under `$HOME`                            | the account that runs it |
| [`skills/`](skills/README.md) | install agent skills into `~/.agents/skills`                            | the same account         |


The folders are independent. Nothing in `agents/` needs `orca/`, and neither
needs `skills/`.

## Before you start

- Linux with systemd and `sudo`.
- A package manager: `apt`, `dnf`, `pacman`, `zypper`, or `apk`.
- A way into the machine: a console, or an existing SSH login.
- Optional: a Tailscale account, for access from outside the local network.

## 1. Put the repo on the server

```sh
git clone https://github.com/Jianyao17/Agents.git
cd Agents
```

Cloning over HTTPS needs no SSH key, so this works before any key is set up.

## 2. Create an agent account

```sh
cd agents
sudo ./setup.sh provision agent1
```

Preview first if you like: `./setup.sh provision agent1 --dry-run` needs no
`sudo` and changes nothing.

`provision` is idempotent. It creates the account and its home, installs
`~/.agents/AGENTS.md`, creates `~/projects`, `~/experiments`, and
`~/worktrees`, allocates a subuid range, enables lingering, and sets up
rootless Docker inside the account. Re-running it only fills in what is
missing. A second agent is just `provision agent2`.

The account gets no password: it is meant to be reached with a key.

## 3. Let your laptop in

Two halves. The key pair is made on the laptop, the public half is installed on
the server.

**On the laptop:**

```sh
ssh-keygen -t ed25519 -a 100 -C "laptop -> agent1" -f ~/.ssh/agent1
```

**On the server:**

```sh
cd ~/Agents/agents

# paste the whole line that `cat ~/.ssh/agent1.pub` printed, between the quotes
sudo ./setup.sh ssh-grant agent1 "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA... laptop -> agent1"

# other ways to hand over the same line
sudo ./setup.sh ssh-grant agent1 /tmp/agent1.pub   # from a file
sudo ./setup.sh ssh-grant agent1 -                 # paste, then Ctrl-D

sudo ./setup.sh ssh-status agent1
```

Quote the pasted key. The comment at the end often contains `->`, and an
unquoted `>` makes the shell write a file instead of passing the argument.

`ssh-grant` writes the file as 700/600 and owned by the agent. Doing that by
hand as root is the usual cause of `Permission denied (publickey)`, because
`sshd` silently refuses a key it cannot own.

**Back on the laptop**, an entry in `~/.ssh/config` keeps the details out of
your head:

```sshconfig
Host 192.168.1.50
    HostName 192.168.1.50        # or the tailnet name, see step 4

Match host 192.168.1.50 user agent1
    IdentityFile ~/.ssh/agent1
    IdentitiesOnly yes
    AddKeysToAgent yes
```

```sh
ssh agent1@192.168.1.50
```

Another agent on the same server is one more `Match`, not a second `Host`.
`IdentitiesOnly yes` offers only that key, and `AddKeysToAgent yes` asks the
passphrase once — so `ssh-agent` has to be running.

### If it still fails


| Symptom                           | Likely cause                                              | Check                                                |
| --------------------------------- | --------------------------------------------------------- | ---------------------------------------------------- |
| `not a file and not a public key` | pasted key missing its quotes, or a typo in the path      | wrap the whole line in `"..."`                       |
| `Permission denied (publickey)`   | key not in *that* account's `authorized_keys`             | `sudo ./setup.sh ssh-status agent1`                  |
| same, but the key is listed       | wrong owner or mode, or home writable by group/other      | `ssh-status` warns about both                        |
| password prompt instead           | you connected as another user, or the key was not offered | `ssh -v agent1@host`, look for `Offering public key` |
| `no such identity: ...`           | an `IdentityFile` for another account applies to you      | `ssh -G agent1@host` lists only your key             |
| `Enter passphrase for key ...`    | key is protected, and not in `ssh-agent` yet              | `ssh-add ~/.ssh/agent1`, then retry                  |
| `HOST IDENTIFICATION HAS CHANGED` | the server was reinstalled                                | `ssh-keygen -R <host>`                               |

## 4. Access from anywhere (optional)

Tailscale gives the server a stable address reachable from outside without
opening a firewall port or forwarding anything.

```sh
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up
tailscale status
```

Then use the tailnet address from step 3, in both `Host` and `Match host`:

```sh
tailscale ip -4          # 100.x.y.z
```

Two things worth knowing:

- When both machines are on the same LAN, traffic stays on the LAN. It does not
leave the house just because Tailscale is involved.
- Key exchange and address discovery still go through Tailscale's control
server on the internet. If the WAN is down, a fresh connection fails even
though both machines are on the same switch. SSH on the LAN is the fallback.

Do not enable `tailscale funnel`. It publishes to the public internet, which is
the opposite of what this setup is for.

## 5. VS Code

Install the **Remote - SSH** extension (Microsoft) in the desktop app, then
connect to `agent1`. There is nothing to install on the server: VS Code copies
its own server into `~agent1/.vscode-server` on first connect and runs it as
that account.

```sh
sudo ./setup.sh ssh-status agent1
```

That last line reports how many `~/.vscode-server/bin/<commit>` directories
exist. Each VS Code update adds one, several hundred MB each, and nothing
removes the old ones. Clearing them out is the only recurring maintenance this
setup needs.

## Day to day


| Task                              | Command                                             |
| --------------------------------- | --------------------------------------------------- |
| create or refresh an agent        | `sudo ./agents/setup.sh provision agent1`           |
| show all agents and their daemon  | `sudo ./agents/setup.sh status`                     |
| add a laptop key                  | `sudo ./agents/setup.sh ssh-grant agent1 <key.pub>` |
| check key ownership and modes     | `sudo ./agents/setup.sh ssh-status agent1`          |
| remove a key                      | `sudo ./agents/setup.sh ssh-revoke agent1`          |
| stop an agent and revoke its keys | `sudo ./agents/setup.sh remove agent1`              |
| delete the account and its home   | `sudo ./agents/setup.sh remove agent1 --purge`      |
| install the Orca server           | `./orca/setup.sh install --network tailscale`       |
| install skills for a user         | `./skills/setup.sh install`                         |


## Security notes

- **A key is a shell.** Anyone holding an agent's private key can do anything
that account can do: read its projects, run its Docker daemon, reach its
network. Treat a laptop key like a login password.
- **Agents are separate users, not a sandbox.** `AGENTS.md` tells an agent to
stay in its work areas; that is a policy, not an OS restriction. Homes are
created with the distro default mode (often 755), so one agent can read
another's files. If you want them unable to, set `HOME_MODE 750` in
`/etc/login.defs` before creating accounts.
- **`remove` revokes access.** Stopping or deleting an account drops the keys
this repo installed, so a removed agent does not keep a working login. Keys
you added by hand are left alone by design.
- **Keep the checkout out of reach.** These scripts run as root with `sudo`. A
checkout that an unprivileged account can write to is a way to get root. Clone
the repo somewhere only root can write, such as `/opt/Agents`, rather than in
a home directory.