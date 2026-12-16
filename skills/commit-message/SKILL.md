---
name: commit-message
description: >-
  Write clear commit messages from staged or unstaged changes, following the
  repository-specific style in AGENTS.md and Conventional Commits as fallback.
  Use for commit messages, commit summaries, or commit review.
---

# Commit Message

Generate one commit message at a time. Use English unless the user requests
another language.

## Workflow

1. Inspect staged changes with `git diff --cached --stat` and
   `git diff --cached`.
2. If nothing is staged, inspect `git diff --stat` and `git diff`, and state
   that the message covers unstaged changes.
3. Search the repository root `AGENTS.md` for commit-style guidance using
   commit-related keywords: `commit`, `git`, `conventional`, `trailer`, or
   `changelog`. Read only the matching section, not the whole file.
4. Check applicable nested `AGENTS.md` files only for directories containing
   changed files. Search those files by the same commit-related keywords and
   read only matching sections.
5. If repository guidance specifies a commit style or format, follow it.
6. Otherwise, read `format.md` and use its General Conventional Commit fallback.
7. Describe the actual behavior change, not filenames. Return the subject
   first; add a body only when the subject cannot carry the reason or impact.
   A body is one paragraph or at most three short bullets — no headings.
   Return only the message.
8. Never run `git add`, `git commit`, `git commit --amend`, or `git reset`
   unless the user explicitly asks.
