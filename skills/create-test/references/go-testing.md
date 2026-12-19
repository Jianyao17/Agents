# Go — testing package

Load this reference for Go projects using the standard `testing` package (and `testify` only if already used by the project).

## Detection and runner

- Manifests/config: `go.mod`, existing `*_test.go` files, package layout, and test helpers.
- Inspect existing tests for package naming (`package foo` vs `package foo_test`), assertion style (`testing` only vs `testify/assert` or `require`), helper patterns, and database/HTTP test setup.
- Targeted commands:
  - Package test: `go test ./pkg/... -run TestFoo`
  - Subtest: `go test ./pkg/... -run 'TestFoo/TC-01'`
  - Single package: `go test ./internal/user -run TestUser`
- If a dependency or test database/config is missing, propose a concrete command or config change and ask permission. Never install or edit `go.mod`/`go.sum` automatically.

## Conventions

- File layout: package → imports → test functions/suite group → shared helpers → numbered subtests.
- Use `//` metadata comments and `t.Run` subtests:
  ```go
  // Test Case 01 - <short behavior title>
  //
  // Precondition:
  // 1. <initial condition>
  func TestUser(t *testing.T) {
      t.Run("TC-01_<Action>_<Condition>_<Outcome>", func(t *testing.T) {
          // Arrange
          // <preparation>

          // Act
          // <action under test>
          result := ...

          // Assert
          // <expected result>
          if result != ... {
              t.Errorf(...)
          }
      })
  }
  ```
- Follow Go conventions: exported test functions use `TestXxx` PascalCase, and subtest names are descriptive strings with `TC-NN` visible, for example `t.Run("TC-01_CreateUser_ValidData_Succeeds", ...)`. Behavior wording defaults to English unless the user requests another language or the surrounding code uses one.
- Body sections use `// Arrange`, `// Act`, and `// Assert` comments, each followed by a one-line description. Omit Arrange when there is nothing to prepare.
- Shared setup uses helpers with `t.Helper()`, and cleanups use `t.Cleanup(...)`. Repeated data creation uses a private helper/builder with a one-line docblock.
- Assertions are explicit: compare exact values and fields, use `t.Fatalf` for unrecoverable setup failures and `t.Errorf` for assertion failures. Use `reflect.DeepEqual` or `testify` only as the project does. Do not add dependencies without permission.
- Store the action result in a variable so assertions can inspect it; reload mutated records before asserting.
- Determinism: inject clocks or fixed timestamps if the project supports it; never depend on real current time or test execution order.
- Integration tests use existing helpers for HTTP (`httptest` when already standard in the project), database, or services. Do not provision databases/Docker or run destructive database commands without permission.

## Format mapping

| Aspect | Go testing |
| --- | --- |
| Group | `func TestX(t *testing.T)` |
| Case | `t.Run(...)` |
| Setup | helpers + `t.Helper()` |
| Assertion | `t.Errorf` / testify |
| Human title | subtest name |
| Comment metadata | `// ...` |

## Parameterized tests

Default to one test per reviewed scenario. For pure input-output matrices, table-driven subtests are acceptable. Keep each row's `TC-NN` traceable in the subtest `name` and preserve the metadata/precondition format. If rows represent separate reviewed behaviors, prefer separate subtests.
