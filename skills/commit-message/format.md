# General Conventional Commit

Use this format only when repository `AGENTS.md` guidance does not specify a
commit style:

```text
<type>(<scope>): <lowercase imperative summary>
```

## Rules

- Types: `feat`, `fix`, `docs`, `refactor`, `test`, `build`, `ci`, `chore`,
  `perf`, `style`, `revert`.
- Scope is optional. Use the affected area.
- Keep the subject lowercase after the colon, with no trailing period and at
  most 72 characters.
- Describe behavior change, not files touched.
- A body is optional: add one only when the reason or impact is not clear from
  the subject.
- Keep the body to one paragraph or at most three short bullets — no headings.
- Wrap body lines at 72 characters.
- Use `BREAKING CHANGE:` in the body for incompatible changes.
- Keep one logical change per commit.
- Do not add AI attribution, `Co-authored-by` trailers, emojis, or
  generated-by text.

## Examples

```text
feat(shares): add duplicate-name protection
fix(storage): reject deleting folders that still contain files
docs(agents): document commit message conventions
refactor(core): centralize share save planning
test(samba): cover rename collisions
```

```text
fix(samba): reload smbd after restoring a snapshot

Undo previously restored the include file without signaling smbd,
so clients kept the old share list until the next manual reload.
```