# Skills manager

A single Bash script to install, update, and remove the skills in this folder
into a user-level skills directory. Default destination: `~/.agents/skills`.

No `sudo`, no package manager, no dependencies beyond Bash and standard Unix
tools. It runs on Linux, macOS, WSL, and Git Bash (Bash 3.2 or newer).

## Usage

```sh
./setup.sh install              # install every skill
./setup.sh install explore      # install one skill
./setup.sh update               # refresh skills that are already installed
./setup.sh update --all         # refresh installed skills and add missing ones
./setup.sh remove explore       # remove one skill
./setup.sh remove --yes         # remove all skills owned by this folder
./setup.sh list                 # show source, target, and install status
```

`update` copies from the current working tree, so run `git pull` first if you
want the latest changes from the repository.

## Options

| Option | Meaning |
| --- | --- |
| `-t, --target DIR` | Destination directory (default `~/.agents/skills`) |
| `-s, --source DIR` | Source directory (default: this script's folder) |
| `-a, --all` | With `update`: also install skills that are missing |
| `-y, --yes` | Skip the removal confirmation |
| `-n, --dry-run` | Print actions without changing files |
| `-h, --help` | Show help |
| `-v, --version` | Show the script version |

The same defaults can be set with `SKILLS_TARGET` and `SKILLS_SOURCE`.

## How it works

- A folder is treated as a skill when it contains `SKILL.md`.
- `install` replaces an existing copy of the same skill; `update` only touches
  skills that are already installed unless `--all` is given.
- `remove` only deletes skills that exist in this repository. Other folders in
  the target directory are left alone.
- Local edits inside an installed skill are overwritten by `install` or
  `update`. Use `list` to spot them: changed copies show as
  `installed (local changes)`.

## Examples

Install to a custom location:

```sh
./setup.sh install --target ~/some/agents/skills
```

Preview a cleanup:

```sh
./setup.sh remove --dry-run
```
