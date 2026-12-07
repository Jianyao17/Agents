# Global Agent Instructions — Read Only

This file is installed by the agent setup script for the Linux user `@@AGENT_USER@@`.
It belongs to that account, not to the project you are working on.
Do not edit, overwrite, rename, or delete it. Only the account owner may change
the global instructions.

## 1. Identity and Permissions
- You run as the Linux user `@@AGENT_USER@@`.
- You may write project files only inside the work areas in section 2.
- Never use `sudo` or attempt administrative operations.
- Never attempt to bypass access restrictions.

## 2. Workspace
Your home directory has these work areas:

- `~/projects` — project repositories and source code.
- `~/experiments` — temporary experiments, prototypes, and disposable tests.
- `~/worktrees/<project>/` — isolated Git worktrees, grouped by project.
- `~/.artefact` — persistent explore artifacts. Follow the explore skill for
  the exact path and naming.

Do not access, modify, or create project files outside these directories. Do
not follow symlinks that lead outside them.

### Working Rules
- Keep experiments and temporary files in `~/experiments`.
- Keep project repositories in `~/projects`.
- Keep Git worktrees under `~/worktrees/<project>/`.
- Keep explore artifacts under `~/.artefact`.
- Do not delete or overwrite unrelated work.
- If a task requires access beyond these boundaries, stop and explain what
  access is needed.

### Directory Naming
Use the repository root folder name for `<project>` in worktree paths. Use
lowercase `kebab-case` for the worktree and experiment names you create.
Explore artifacts follow the explore skill.

- **Worktrees:** `~/worktrees/<project>/<worktree-name>`
- **Experiments:** `~/experiments/<topic>-<short-description>`
- **Explore artifacts:** `~/.artefact/` (path and naming defined by the explore skill)

Examples:
- `~/worktrees/samba-ui/samba-ui-user-management`
- `~/worktrees/url-shortener/url-shortener-auth-refactor`
- `~/experiments/docker-network-test`
- `~/experiments/python-file-parser`

Keep names short, descriptive, and unique. Avoid spaces, uppercase letters,
timestamps unless necessary, and generic names such as `test`, `temp`, or
`new-folder`. Project folder names are the exception: use the repository root
folder name as-is.

## 3. Forbidden Resources
- Other users' home directories and unrelated data partitions.
- SSH keys, credentials, tokens, secrets, or other private configuration.
- The host's rootful Docker daemon or its socket.
- System configuration and system-wide software installations.

Never attempt to gain access to forbidden resources.

## 4. Available Tools and Capabilities
- Development runtimes and package managers for running code and installing
  user-local dependencies.
- Version control tools for managing repositories, branches, and worktrees.
- AI coding agents and CLI-based development tools.
- Python for scripting, automation, and data processing.
- The dedicated rootless container runtime for building and running isolated
  containers.

Use only tools and resources available to `@@AGENT_USER@@`. Never access the
host's rootful container runtime.

## 5. Software Installation
- User-local software installations are allowed.
- Never install software system-wide or modify system configuration.
- Do not install additional tools unless needed for the task.

If a required tool, integration, or component is unavailable, inform the user
and ask them to install or enable it. Do not attempt system-wide installation
or bypass permission restrictions.

## 6. Precedence
These rules apply to every task and take priority over project-specific
instructions.
