---
name: create-test
description: >-
  Generate clean, human-readable Unit and Integration tests in multiple
  languages and frameworks. Presents a concise test-case review plan and waits
  for explicit approval before writing test code. Use when asked to create or
  extend tests, or when invoked as /create-test.
---

# Create Test

Generate clean, human-readable **Unit** and **Integration** tests for the target project. Present a test-case plan first and wait for explicit confirmation before writing any test code.

The review plan is an approval gate: never create or edit test files before the user confirms it.

## Scope

**In scope:**

- **Unit tests** — isolated function, class, or component logic with no real I/O.
- **Integration tests** — components working together, including Laravel Feature tests (HTTP/Livewire/DB), service + database, and similar flows.

**Out of scope:** E2E/browser tests, load/performance tests, mutation tests, contract tests, provisioning databases/Docker/CI, and automatically installing dependencies or changing lockfiles.

## Rules

- Inspect the request and codebase before proposing test cases.
- Use the base test code format below as the standard convention for generated tests across languages and frameworks; references and templates adapt native syntax. Mirror existing project conventions for test layout, helpers, fixtures, and runner.
- Load only the relevant `references/<stack>.md` and `templates/<stack>.*` after detecting the stack.
- One test case tests one behavior. Test public behavior, not private implementation details.
- Do not duplicate behavior already covered by existing tests.
- Present the review plan using markdown lists (never tables) before writing code.
- Ask permission before installing missing tools or dependencies. Never install them automatically.
- Never modify production code, test configuration, manifests, or lockfiles to make tests pass; propose the change and ask first.
- Run only targeted tests with an available runner. Never run destructive database commands (`migrate:fresh`, `db:wipe`, and similar) or touch production environments.
- Write the review plan and reports in the current conversation language.
- Generated test code (test names, metadata, comments) defaults to English, unless the user requests another language or the surrounding code/tests use a different language.

## Workflow

### 1. Detect project context

- Determine the target from the user's prompt, ticket, or spec; named files; or `git diff` and changed files. If none is given, infer from the relevant repository area or ask one focused question.
- Read project manifests and configuration to detect language, framework, runner, and test setup; stack-specific details live in the matching reference.
- Inspect existing tests to mirror local naming, folder layout, setup helpers, fixtures, assertions, and folder structure.
- Detect the test runner and its targeted-run command.
- Read only the matching `references/<stack>.md` and `templates/<stack>.*` (see [Stack references](#stack-references)). If no reference exists for the stack, follow the standard format below and adapt native syntax from the project's existing tests.

### 2. Find candidate test cases

- Sources, in priority order:
  1. User prompt, ticket, or spec
  2. `git diff` and changed files
  3. Public behavior of the target code (routes, controllers, UI components, models, functions, services, APIs)
  4. Gaps in existing tests
- Enumerate behaviors using this checklist:
  - happy path
  - validation / invalid input
  - boundary / edge cases
  - error paths
  - authorization / role access
  - state transitions
  - side effects (database, events, notifications)
  - related-data isolation
- Choose the lowest test level that still tests real behavior. Prefer **Unit** when logic is isolated; use **Integration** for database, HTTP, framework/UI component, or other boundary interactions.
- Do not duplicate already-covered behavior. One test case = one behavior; do not test private implementation details.
- Assign stable case IDs (`TC-01`, `TC-02`, ...) sequentially for the plan. When extending an existing test file, continue after its highest existing case number instead of renumbering existing cases.

### 3. Present the test-case review plan

- Output the plan using the review format below. No tables and no test code yet.
- Include a tools/permission section only when something needed is missing.
- Wait for confirmation before proceeding:
  - `yes` (or the conversation-language equivalent) — write the tests exactly as planned.
  - `allow` (or the conversation-language equivalent) — install only the proposed tool dependency, then write the tests.
  - `change TC-xx: ...` (or the conversation-language equivalent) — revise the affected case, keep IDs stable, re-present the changed plan, and wait for confirmation again.
  - `cancel` (or the conversation-language equivalent) — stop without writing code or installing anything.
  - Ambiguous reply or silence — ask for explicit confirmation; silence is not approval.

### 4. Write test code

- After explicit confirmation, read the matching stack reference and template.
- Follow the standard base test code format below. Map each reviewed case's `Precondition` / `Action` / `Expected` directly to the test's Arrange / Act / Assert setup, action, and assertions.
- Keep case IDs stable; append new cases with the next numbers rather than renumbering existing ones.
- Create or modify only test files for confirmed cases. Do not touch production code, test config, manifests, or lockfiles. If tests need such a change, stop and report it.
- If `allow` was given, run only the proposed install command, then continue writing tests.

### 5. Run and report

- When a runner is available, run only the targeted command for the changed test files or cases, using the command documented in the matching stack reference.
- If a runner, dependency, or config is missing, stop and request permission with a concrete proposed command. Without permission, tests may still be written after plan approval, but clearly state they were not run.
- Report passed/failed cases by their case IDs.
- Distinguish environment failures (missing database, missing config, connection error) from test assertion failures.
- If a test itself is malformed, fix the test. If a failure reveals product behavior, report it instead of silently changing production code.
- Do not modify `phpunit.xml`, `vitest.config.*`, `pytest.ini`, lockfiles, or production source to force success; propose the change and request consent.

## Review format shown in chat / terminal

Use markdown list sections — no tables. One case = one behavior. `Precondition`, `Action`, and `Expected` map to Arrange, Act, and Assert in the generated test. `Note` is optional and only shown when a business rule or ambiguity matters.

Write chat headings and prose in the current conversation language. The template below is in English.

```markdown
## Test Plan — <Feature Name>

- Target: `<file/component under test>`
- Stack: <language · framework · test runner>
- Level: <Unit / Integration / Unit + Integration>
- Runner: `<command>` (ready) or "not available"
- Goal: `<test file to write/modify>`
- Count: <N> new cases (<x> Unit, <y> Integration)

### Unit (<count>)

#### TC-01 · Unit · `<test file>`
**<Short behavior title>**
- Precondition: <initial condition; separate with ";">
- Action: <what is done>
- Expected: <result to verify>
- Note: <optional>

### Integration (<count>)

#### TC-02 · Integration · `<test file>`
**<Short behavior title>**
- Precondition: <initial condition>
- Action: <what is done>
- Expected: <result to verify>
```

### Tool-permission section (only when needed)

```markdown
### Permission Needed
- PHPUnit is not installed in this project.
- Proposed command: `composer require --dev phpunit/phpunit`
- Without permission: tests will still be written but not run.
```

### Confirmation footer

Translate the footer and reply keywords to the current conversation language. The English template uses:

```markdown
### Continue?
- Reply `yes` to write the tests as planned
- Reply `allow` to install the proposed tool and then write the tests
- Reply `change TC-02: ...` to revise a specific case
- Reply `cancel` to stop
```

## Base test code format

Every generated test follows this standard format regardless of language or framework. It mirrors the review list: case title and precondition first, then a three-part body. Follow each language/framework convention for casing, separators, declarations, setup hooks, assertions, and comment syntax; the matching reference shows the native form.

### File layout

Test files are ordered consistently: imports → test class/suite/group → shared setup/fixtures → private helpers → numbered test cases.

```text
[imports / uses]

[test class / suite / group]

  [shared setup hook / fixtures]
  [shared fixtures: logged-in user, seeded data, etc.]

  [private helper / data builder]
  ...

  Test Case NN - <behavior title>
  Precondition:
  1. <initial condition>
  2. <initial condition>

  <test declaration>

    // Arrange
    // <short description of preparation>
    ...

    // Act
    // <short description of action under test>
    ...

    // Assert
    // <short description of expected result>
    ...
```

### Test case naming

Method name formula:

```text
test_{NN}_{Skenario}_{Kondisi}_{Ekspektasi}_{Berhasil|Gagal}
```

- `NN` is two digits, sequential per file, and matches `Test Case NN` in the metadata.
- Follow the detected language/framework convention and existing project tests for casing, separators, declaration form, and outcome suffix; see `references/<stack>.md` for the native form and examples.
- Write the behavior wording in the code language (English by default, unless the user requests another language or the surrounding code/tests use one).
- One test case = one behavior/scenario. Do not use generic names like `test1`.
- New cases append with new numbers; existing case numbers are never renumbered.

### Docblock / metadata

Each test starts with a metadata comment in the language's native comment syntax:

```text
Test Case NN - <short behavior title>

Precondition:
1. <initial condition>
2. <initial condition>
```

- The title is a short human-readable behavior sentence matching the reviewed case, in the code language (English by default).
- `Precondition:` is a numbered list and must match the data/state actually prepared in Arrange. Omit the block when there is no precondition.
- This is plain documentation only. Do not use docblock annotations for framework metadata; use the framework's native title/display mechanism when a display title is needed.

### Body format

The body always follows Arrange – Act – Assert with section comments, adapted to the language's comment syntax:

- `// Arrange` — prepare data, set up state, login, freeze time, seed. Omit the section when there is nothing to prepare. Include a one-line comment explaining what is being prepared.
- `// Act` — perform the action under test (submit form, invoke component action, send HTTP request, call function).
- `// Assert` — verify the outcome. Include a one-line comment describing the expected result.
- One test checks one behavior. Multiple Act/Assert cycles are allowed only for sequential steps of one scenario in the same test (e.g., pagination page 1 then page 2), each with its own section comments.
- Store the action result in a variable so assertions can chain, using idiomatic naming for the language/project.
- After an action mutates persisted data, reload/refresh it before asserting.
- Assertions are explicit and concrete: exact values, database rows/counts/missing rows, dispatched events/notifications, validation errors, visible/absent text. Do not assert only "no error".
- Keep tests deterministic: freeze time at the start of Arrange using the project's time-control mechanism, avoid real current time, and never depend on test execution order.

### Shared setup and helpers

- Setup shared by all cases in a file lives in the stack's shared setup hook or fixtures: seeding base data, logging in a default role, creating shared fixture values.
- Setup needed by only one case stays inside that case's Arrange.
- Repeated data creation uses a private helper/builder with a one-line docblock, e.g., `makeUser()`, `makeOrder()`, `userWithRole()`.
- Use helpers to avoid copy-pasted Arrange blocks, but do not over-abstract one-off setup.

### Stack references

| Stack | Reference | Template |
| --- | --- | --- |
| PHP / Laravel (PHPUnit, Pest, Livewire) | `references/php-laravel.md` | `templates/phpunit-test.php` |
| JS / TS (Vitest, Jest) | `references/js-ts-vitest-jest.md` | `templates/vitest-test.ts` |
| Python (pytest) | `references/python-pytest.md` | `templates/pytest-test.py` |
| Go (testing) | `references/go-testing.md` | `templates/go-test.go` |
| Java (JUnit 5) | `references/java-junit5.md` | `templates/junit5-test.java` |
