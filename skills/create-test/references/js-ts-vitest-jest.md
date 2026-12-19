# JS / TS — Vitest and Jest

Load when: testing a JavaScript or TypeScript project with Vitest or Jest.
Template: `templates/vitest-test.ts`

## Detection and runner

- Manifests/config: `package.json`, `vitest.config.*`, `vite.config.*`, `jest.config.*`, and existing `*.test.*` / `*.spec.*` / `__tests__/` files.
- Inspect existing tests for runner (`vitest` vs `jest`), globals, setup files, helpers, fixtures, assertion style, and folder layout.
- Respect the package manager (`package-lock.json` → npm, `pnpm-lock.yaml` → pnpm, `yarn.lock` → yarn, `bun.lockb` → bun) and existing scripts.
- Targeted commands: `npx vitest run path/file.test.ts`; `npx jest path/file.test.ts`; prefer the package script form when present (for example `pnpm test -- path/file.test.ts`).
- Missing runner: propose the package-manager install command and ask permission; never install or edit `package.json` or lockfiles without consent.

## File layout and naming

- Order: imports → `describe()` group → shared setup (`beforeEach` / fixtures) → private helpers → numbered test cases.
- Use `//` metadata comments and `it()` cases: `it('TC-01 - Create user with valid data succeeds', async () => { ... })`; keep `TC-NN` visible in the title or metadata comment.
- Use `async () => { ... }` and `await` for async actions. Behavior wording defaults to English unless the user requests another language or surrounding code/tests use one.

## Setup, fixtures, and helpers

- Shared setup lives in `beforeEach()` / `afterEach()` or project fixtures; one-off setup stays inside that case's Arrange.
- Every helper function gets a simple one-line comment describing its purpose; repeated data creation uses a private camelCase helper such as `makeUser()`. Do not over-abstract one-off setup.
- Clean up timers and mocks in `afterEach()` (`vi.restoreAllMocks()`, `jest.restoreAllMocks()`).

## Assertions and determinism

- Assert explicit outcomes: `toBe`, `toEqual`, `toStrictEqual`, `toContain`, `toMatchObject`, `toHaveBeenCalledWith`, `toThrow`, `rejects.toThrow`. Never assert only "no error".
- Store the action result in a variable (`const res = await ...`) so assertions can chain.
- Determinism: use `vi.useFakeTimers()` + `vi.setSystemTime(...)` or Jest equivalents; restore timers and never depend on real current time or test order.
- Adapt runner APIs (`vi.fn()` / `vi.mock()` vs `jest.fn()` / `jest.mock()`) to the detected runner.

## Integration notes

- Use the project's existing test setup for services, HTTP handlers, or test databases; do not provision databases/Docker or add helpers without permission.
- Mirror existing testing-library or assertion helpers (for example React Testing Library) when present.

## Format mapping

| Aspect | Vitest / Jest |
| --- | --- |
| Group | `describe()` |
| Case | `it('...', () => {})` |
| Setup | `beforeEach()` / fixtures |
| Assertion | `expect(...).toBe(...)` |
| Human title | string in `it()` |
| Comment metadata | `// ...` |

## Parameterized tests

- Default to one test per reviewed scenario. For pure input-output matrices, `it.each` / `test.each` is acceptable.
- Keep each row's `TC-NN` traceable in its title or metadata and preserve the metadata/precondition format; separate reviewed behaviors stay separate `it()` cases.
