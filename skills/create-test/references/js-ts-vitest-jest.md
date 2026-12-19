# JS / TS — Vitest and Jest

Load this reference for JavaScript or TypeScript projects using Vitest or Jest.

## Detection and runner

- Manifests/config: `package.json`, `vitest.config.*`, `vite.config.*`, `jest.config.*`, and existing `*.test.*` / `*.spec.*` / `__tests__/` files.
- Inspect existing tests for framework (`vitest` vs `jest`), globals setup, helpers, fixtures, and folder layout.
- Respect the project's package manager (`package-lock.json` → npm, `pnpm-lock.yaml` → pnpm, `yarn.lock` → yarn, `bun.lockb` → bun) and existing scripts.
- Targeted commands:
  - Vitest: `npx vitest run path/file.test.ts`
  - Jest: `npx jest path/file.test.ts`
  - If the project uses a package-manager script, prefer its targeted form (for example `pnpm test -- path/file.test.ts` or `npm test -- path/file.test.ts`).
- If the runner is missing, propose a concrete command such as `npm install --save-dev vitest` (using the project's package manager) and ask permission. Never install automatically and never edit `package.json` or lockfiles without consent.

## Conventions

- File layout: imports → `describe()` group → shared setup (`beforeEach` / fixtures) → private helper functions → numbered test cases.
- Use the metadata comment with `//` syntax, then the case in `it()`:
  ```ts
  // Test Case 01 - <short behavior title>
  //
  // Precondition:
  // 1. <initial condition>
  it('TC-01 - <behavior sentence>', () => {
    // Arrange
    // <preparation>

    // Act
    // <action under test>
    const result = ...;

    // Assert
    // <expected result>
    expect(result).toBe(...);
  });
  ```
- Follow the project's JS/TS convention: helper functions use camelCase, while test case titles are strings in `it()`. Typical form: `it('TC-01 - Create user with valid data succeeds', () => { ... })`. Keep `TC-NN` visible in the title or metadata comment; behavior wording defaults to English unless the user requests another language or the surrounding code uses one.
- Body sections use `// Arrange`, `// Act`, and `// Assert` comments, each followed by a one-line description of what is prepared, performed, or verified.
- Use `beforeEach()` for shared setup (fixtures, mocks, cleanup) and private helper functions for repeated data creation (for example `makeUser()`). Do not over-abstract one-off setup.
- Assertions are explicit and concrete: `toBe`, `toEqual`, `toStrictEqual`, `toContain`, `toMatchObject`, `toHaveBeenCalledWith`, `toThrow`, `rejects.toThrow`, and similar. Do not assert only "no error".
- Async tests are `async () => { ... }` and `await` the action. Store the action result in a variable (`const res = ...`) when assertions chain on it.
- Deterministic time: use `vi.useFakeTimers()` + `vi.setSystemTime(...)` (Vitest) or `jest.useFakeTimers()` + `jest.setSystemTime(...)` (Jest); restore timers in `afterEach()`. Never depend on real current time or test order.
- Clean up mocks/fakes in `afterEach()` (`vi.restoreAllMocks()`, `jest.restoreAllMocks()`) when the test replaces implementations.
- Integration tests use the project's existing test setup for services, HTTP handlers, or test databases. Do not provision databases/Docker or install new integration helpers without permission.
- Vitest and Jest mostly share syntax; adapt imports (`import { describe, expect, it, vi } from 'vitest'`) and mocking APIs (`vi.fn()` / `vi.mock()` vs `jest.fn()` / `jest.mock()`) to the detected runner.
- If the project uses a different assertion helper or testing library (for example React Testing Library), mirror existing tests and keep the same AAA/metadata structure.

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

Default to one test per reviewed scenario. For pure input-output matrices, `it.each` / `test.each` (Vitest or Jest) is acceptable. Keep each row's `TC-NN` traceable in its title or metadata comment and preserve the metadata/precondition format. If rows represent separate reviewed behaviors, prefer separate `it()` cases.
