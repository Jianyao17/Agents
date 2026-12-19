# Python — pytest

Load when: testing a Python project with pytest (or a pytest-compatible setup).
Template: `templates/pytest-test.py`

## Detection and runner

- Manifests/config: `pyproject.toml`, `pytest.ini`, `tox.ini`, `setup.cfg`, `conftest.py`, and existing `tests/test_*.py` files.
- Inspect existing tests for fixtures, `conftest.py` helpers, markers, layout, assertion style, and runner environment.
- Respect the existing environment: prefer `uv run pytest`, `poetry run pytest`, `python -m pytest`, or `pytest` as configured.
- Targeted command: `pytest tests/test_foo.py::test_bar` (or `python -m pytest ...`).
- Missing runner/plugin: propose the project-appropriate install/config command and ask permission; never install or edit `pyproject.toml`, lockfiles, or pytest config without consent.

## File layout and naming

- Order: imports → module/class → shared fixtures (`conftest.py` or local) → private helpers → numbered test functions.
- Use `#` metadata comments and lowercase `snake_case` test names: `def test_01_create_user_valid_data_succeeds():`.
- Class-based tests keep the metadata and number in the method name; mirror the project's module/class style.
- Behavior wording defaults to English unless the user requests another language or surrounding code/tests use one.

## Setup, fixtures, and helpers

- Shared setup uses pytest fixtures (`@pytest.fixture` in the module or `conftest.py`); one-off setup stays inside that case's Arrange.
- Every helper function and fixture gets a simple one-line docstring; repeated data creation uses a private helper such as `make_user(...)`.
- Use `monkeypatch`, `tmp_path`, or `mocker` only when already available in the project.

## Assertions and determinism

- Assert concrete outcomes: exact values, collection contents, attributes, `pytest.raises(...)`, and side effects. Never assert only "no error".
- Determinism: use `freezegun` or another existing time helper only if already a dependency; otherwise inject a clock/time value through fixtures or parameters. Never depend on real current time or test order.

## Integration notes

- Use existing fixtures and setup for databases, services, or HTTP clients; do not provision databases/Docker or run destructive database commands without permission.
- Do not add plugins or pytest configuration without permission.

## Format mapping

| Aspect | pytest |
| --- | --- |
| Group | module/class |
| Case | `def test_...():` |
| Setup | fixtures |
| Assertion | `assert ...` |
| Human title | docstring/name |
| Comment metadata | `# ...` |

## Parameterized tests

- Default to one test per reviewed scenario. For pure input-output matrices, `@pytest.mark.parametrize` is acceptable.
- Keep each row's `TC-NN` traceable in `ids` and preserve the metadata/precondition format; separate reviewed behaviors stay separate test functions.
