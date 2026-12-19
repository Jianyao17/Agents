# Go — testing package

Load when: testing a Go project with the standard `testing` package (and `testify` only when already used).
Template: `templates/go-test.go`

## Detection and runner

- Manifests/config: `go.mod`, existing `*_test.go` files, package layout, and test helpers.
- Inspect existing tests for package naming (`package foo` vs `package foo_test`), assertion style (`testing` vs `testify/assert` or `require`), helper patterns, and HTTP/DB setup.
- Targeted commands: `go test ./pkg/... -run TestFoo`; subtest `go test ./pkg/... -run 'TestFoo/TC-01'`; single package `go test ./internal/user -run TestUser`.
- Missing dependency/config: propose a concrete command or change and ask permission; never install or edit `go.mod`/`go.sum` automatically.

## File layout and naming

- Order: package → imports → test functions/suite group → shared helpers → numbered subtests.
- Use `//` metadata comments and exported `TestXxx` functions containing `t.Run` subtests.
- Subtests use descriptive strings with `TC-NN`: `t.Run("TC-01_CreateUser_ValidData_Succeeds", ...)`.
- Behavior wording defaults to English unless the user requests another language or surrounding code/tests use one.

## Setup, fixtures, and helpers

- Every helper function and helper method gets a simple one-line comment describing its purpose; shared helpers call `t.Helper()` and cleanup uses `t.Cleanup(...)`.
- Repeated data creation uses a private helper/builder.
- Setup shared by a group can live in the parent `TestXxx` function; one-off setup stays inside the subtest's Arrange.

## Assertions and determinism

- Assert concrete outcomes: exact values/fields, `reflect.DeepEqual`, or project `testify` assertions; use `t.Fatalf` for unrecoverable setup failures and `t.Errorf` for assertion failures. Never assert only "no error".
- Store the action result in a variable and reload mutated records before asserting.
- Determinism: inject clocks or fixed timestamps; never depend on real current time or test order.

## Integration notes

- Use existing helpers for HTTP (`httptest` when already used), databases, or services; do not provision databases/Docker or run destructive database commands.
- Do not add dependencies or edit module files without permission.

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

- Default to one test per reviewed scenario. For pure input-output matrices, table-driven subtests are acceptable.
- Keep each row's `TC-NN` traceable in the subtest `name` and preserve the metadata/precondition format; separate reviewed behaviors stay separate subtests.
