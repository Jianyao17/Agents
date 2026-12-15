# Agent setup 

Give an agent its own Linux account with its own **rootless Docker**:

```sh
cd agents
sudo ./setup.sh provision agent1 --smoke
```

```text
Plan
   agent            agent1
   home             /home/agent1

Agent user
 [ok] created agent1
 [ok] subuid/subgid agent1:196608:65536
 [ok] lingering enabled (daemon survives logout)

Dependencies
 [ok] base packages already installed
 [ok] newuidmap: /usr/bin/newuidmap

Rootless Docker
 -> falling back to the official rootless bundle in ~agent1/.local
 [ok] rootless tooling ready

Rootless daemon
 [ok] listening on /run/user/1001/docker.sock

Docker context
 [ok] context 'rootless' is now the default for agent1

Verification
 [ok] daemon reachable (server 28.x.x)
 [ok] agent1 can run containers through rootless Docker
```

## Layout

```text
agents/
├── setup.sh          # core: colours, output, run()/as_sh(), package manager,
│                     #       argument parsing, module loading, dispatch
├── AGENTS.md         # template installed as ~<name>/.agents/AGENTS.md
└── lib/
    ├── provision.sh  # provision — the ordered pipeline
    ├── user.sh       # create-user, status, remove + subuid/linger/registry
    ├── instructions.sh # instructions — render AGENTS.md for an agent
    ├── workspace.sh  # workspace — projects/experiments/worktrees layout
    ├── ssh.sh        # ssh-grant, ssh-revoke, ssh-status per account
    ├── docker.sh     # install-docker + rootless binaries/daemon/context
    └── tools.sh      # tools — sample extension, install packages per agent
```

`setup.sh` never needs editing to add functionality: it holds only what every
command shares. The pipeline itself is a module, so even it is easy to read in
one piece.

## Commands


| Command                 | Module             | Purpose                                   |
| ----------------------- | ------------------ | ----------------------------------------- |
| `provision <name>`      | `lib/provision.sh` | the whole pipeline, safe to re-run        |
| `create-user <name>`    | `lib/user.sh`      | account, subuid, linger, registry, AGENTS.md |
| `instructions <name>`   | `lib/instructions.sh` | render and install `~/.agents/AGENTS.md` |
| `workspace <name>`      | `lib/workspace.sh` | projects/experiments/worktrees layout     |
| `ssh-grant <name> [key]` | `lib/ssh.sh`  | install a public key for an account       |
| `ssh-revoke <name> [key]` | `lib/ssh.sh` | remove the keys this repo installed      |
| `ssh-status [name]`     | `lib/ssh.sh`       | ownership, modes, installed keys          |
| `install-docker <name>` | `lib/docker.sh`    | rootless Docker into an existing account  |
| `status [name]`         | `lib/user.sh`      | who is provisioned, daemon state          |
| `remove <name>`         | `lib/user.sh`      | stop Docker, revoke keys, keep the account |
| `remove <name> --purge` | `lib/user.sh`      | also delete the account and its home      |
| `tools <name> [pkg...]` | `lib/tools.sh`     | list or install tools for an agent        |


Options: `--dry-run`, `-y/--yes`, `-v/--verbose`, `--smoke`, `--repo`,
`--purge`, `--force`. Help: `./setup.sh` or `./setup.sh help <command>`.

```sh
./setup.sh provision agent1 --dry-run        # preview, no sudo needed
sudo ./setup.sh provision agent1 --smoke      # full run + container test
sudo ./setup.sh workspace agent1              # projects/experiments/worktrees
sudo ./setup.sh instructions agent1           # refresh ~/.agents/AGENTS.md
sudo ./setup.sh tools agent1 htop tmux        # give the agent some tools
sudo ./setup.sh ssh-grant agent1 /tmp/agent1.pub  # let a laptop in
sudo ./setup.sh ssh-status agent1             # owner, mode, key count
sudo ./setup.sh status
sudo ./setup.sh remove agent1 --purge         # typed confirmation, or --force
```

A second agent is just another name: `sudo ./setup.sh provision agent2`.

## SSH access

An agent account is created without a usable password, so the only way in is a
public key. Create the account first: `authorized_keys` lives inside its home.

```sh
sudo ./setup.sh create-user agent1                  # or `provision`

# the key line itself, quoted
sudo ./setup.sh ssh-grant agent1 "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAA... laptop -> agent1"
# from a file, or pasted on stdin until Ctrl-D
sudo ./setup.sh ssh-grant agent1 /tmp/agent1.pub
sudo ./setup.sh ssh-grant agent1 -

sudo ./setup.sh ssh-status agent1
```

`ssh-grant` creates `~agent1/.ssh` as 700 and `authorized_keys` as 600, both
owned by the account. Getting that wrong is the usual reason `sshd` answers
`Permission denied (publickey)` without saying anything useful, so the command
does the chown and chmod itself instead of relying on `>>`.

The laptop side is your own key pair. Nothing is generated on the server:

```sh
ssh-keygen -t ed25519 -a 100 -C "laptop -> agent1" -f ~/.ssh/agent1
cat ~/.ssh/agent1.pub                               # paste this on the server
ssh -i ~/.ssh/agent1 agent1@<host>                  # one-off, no config needed
```

For regular use, put the key in `~/.ssh/config` instead of carrying `-i`:
[step 3 of the root README](../README.md#3-let-your-laptop-in).

Keys installed here are recorded in `/var/lib/agents/keys/<name>`. That is what
lets `ssh-revoke` and `remove` take back exactly the access this repo granted
and leave hand-added keys alone:

```sh
sudo ./setup.sh ssh-revoke agent1          # every key this repo installed
sudo ./setup.sh ssh-revoke agent1 old.pub  # one specific key
sudo ./setup.sh remove agent1              # revokes too, account kept
```

VS Code connects through the same account with the **Remote - SSH** extension.
On first connect it installs itself into `~agent1/.vscode-server`; there is no
server-side daemon and no extra port. `ssh-status` reports how many version
directories have piled up there.

## Adding a command

1. copy `lib/tools.sh` to `lib/yourthing.sh`
2. replace its `register` line and `cmd_...` function
3. add one `source` line in `setup.sh` (the "Modules" block)

```sh
# lib/yourthing.sh
register "hello <name>" "does something nice"

cmd_hello() {
  require_agent_user          # or require_name
  require_root
  step "Hello $NAME"
  as_sh "$NAME" 'echo hi'     # runs inside the agent account
  ok "done"
}
```

```sh
# setup.sh — Modules block
source "$LIB_DIR/yourthing.sh"
```

`./setup.sh hello agent1` now exists, shows up in the help text, and picks up
`--dry-run`/`-v` for free.

Ready-made pieces from the core:


| Helper                                                 | Use                                                   |
| ------------------------------------------------------ | ----------------------------------------------------- |
| `run` / `run_sh`                                       | root command, honours `--dry-run` and `-v`            |
| `as_sh <user> <cmd>`                                   | run a command inside the agent, clean environment     |
| `have` / `must_have`                                   | probe (always "missing" in dry-run) or die            |
| `pm_try` / `pm_any`                                    | install one package, or the first available candidate |
| `ensure_deps`                                          | shared dependency + `newuidmap` check                 |
| `require_name` / `require_agent_user` / `require_root` | argument checks                                       |
| `confirm` / `confirm_typed`                            | y/N and typed confirmation, skipped in dry-run        |
| `ok` `warn` `info` `die` `step` `kv`                   | coloured output                                       |


To put a step into `provision`, add one call in `lib/provision.sh`:

```sh
create_agent_user
create_workspace
ensure_deps
install_rootless
start_daemon
make_context
verify
your_step_here          # <- new
```

## Notes

- `AGENTS.md` next to `setup.sh` is a template. `@@AGENT_USER@@` is replaced
  with the account name, and `create-user`/`provision` install the result as
  `~<name>/.agents/AGENTS.md`. Re-running either command refreshes it.
- `workspace` creates `~/projects`, `~/experiments`, and `~/worktrees`. It does
  not create `~/.artefact`; the explore skill creates artifact folders there
  when needed.
- The agent is **never** added to the host `docker` group, so it cannot reach
the host's rootful daemon — only its own rootless one.
- All agent-side commands run through `runuser` with `env -i`, so nothing from
root's environment leaks into the account.
- `provision` is idempotent: an existing account is reused, installed packages
are skipped.
- Rootless binaries come from `PATH` → distro package → official user-local
bundle; `--repo` additionally allows Docker's official package repository.
- State lives in `/var/lib/agents/registry` (override with `AGENTS_STATE_DIR`).
  Keys installed by `ssh-grant` are recorded next to it, in
  `/var/lib/agents/keys/<name>`, which is how `ssh-revoke` knows what it may
  remove.
- Requires systemd, one of apt/dnf/pacman/zypper/apk/yum, and `sudo`.