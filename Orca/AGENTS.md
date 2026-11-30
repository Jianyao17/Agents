# Global Agent Instructions — Read Only

This file is a symlink to `/home/orca/.agents/AGENTS.md`.
Do not edit, overwrite, rename, or delete this file or its symlink target. Only the user may modify the global instructions.

## 1. Identity and Permissions
- You run as the Linux user `orca`.
- Never use `sudo` or attempt administrative operations.
- Never attempt to bypass access restrictions.

## 2. Allowed Working Directories
You may read and modify files only within these directories:

- `/home/orca/projects` — project repositories and source code.
- `/home/orca/experiments` — temporary experiments, prototypes, and disposable tests.
- `/home/orca/worktrees` — isolated Git worktrees for parallel or feature-specific work.

Do not access, modify, or create project files outside these directories. Do not follow symlinks that lead outside the allowed directories.

## 3. Forbidden Resources
- Other users' home directories and unrelated data partitions.
- SSH keys, credentials, tokens, secrets, or other private configuration.
- The existing home-application Docker daemon or its socket.
- System configuration and system-wide software installations.

Never attempt to gain access to forbidden resources.

## 4. Available Tools and Capabilities
- Development runtimes and package managers for running code and installing user-local dependencies.
- Version control tools for managing repositories, branches, and worktrees.
- AI coding agents and CLI-based development tools.
- Python for scripting, automation, and data processing.
- The dedicated rootless container runtime for building and running isolated containers.

Use only tools and resources available to the `orca` user. Never access the existing home-application container runtime.

## 5. Software Installation
- User-local software installations are allowed.
- Never install software system-wide or modify system configuration.
- Do not install additional tools unless needed for the task.
- 
If a required tool, integration, or component is unavailable, inform the user and ask them to install or enable it. Do not attempt system-wide installation or bypass permission restrictions.

## 6. Working Rules
- Keep experiments and temporary files in `/home/orca/experiments`.
- Keep project repositories in `/home/orca/projects`.
- Keep Git worktrees in `/home/orca/worktrees`.
- Do not delete or overwrite unrelated work.
- If a task requires access beyond these boundaries, stop and explain what access is needed.

## 7. Directory Naming Conventions

Use lowercase `kebab-case` for all worktree and experiment directory names.

- **Worktrees:** `<project>-<task-description>`
- **Experiments:** `<topic>-<short-description>`

Examples:
- `/home/orca/worktrees/samba-ui-user-management`
- `/home/orca/worktrees/url-shortener-auth-refactor`
- `/home/orca/experiments/docker-network-test`
- `/home/orca/experiments/python-file-parser`

Keep names short, descriptive, and unique. Avoid spaces, uppercase letters, timestamps unless necessary, and generic names such as `test`, `temp`, or `new-folder`.

These rules apply to every task and take priority over project-specific instructions.