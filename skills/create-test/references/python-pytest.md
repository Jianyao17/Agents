# Python — pytest

Load this reference for Python projects using pytest (or pytest-compatible setups).

## Detection and runner

- Manifests/config: `pyproject.toml`, `pytest.ini`, `tox.ini`, `setup.cfg`, `conftest.py`, and existing `tests/test_*.py` files.
- Inspect existing tests for fixtures, `conftest.py` helpers, markers, directory layout, and assertion style.
- Respect the project environment: prefer an existing virtual environment or runner command (`uv run pytest`, `poetry run pytest`, `python -m pytest`, or `pytest` as configured by the project).
- Targeted command: `pytest tests/test_foo.py::test_bar` (or `python -m pytest tests/test_foo.py::test_bar`).
- If pytest or a plugin is missing, propose a concrete command such as `python -m pip install pytest` (or the project's dependency manager equivalent) and ask permission. Never install automatically and never edit `pyproject.toml`, lockfiles, or pytest config without consent.

## Conventions

- File layout: imports → module/class → shared fixtures (`conftest.py` or local fixtures) → private helpers → numbered test functions.
- Use `#` metadata comments and identifier-based test names:
  ```python
  # Test Case 01 - <short behavior title>
  #
  # Precondition:
  # 1. <initial condition>
  def test_01_<action>_<condition>_<outcome>():
      # Arrange
      # <preparation>

      # Act
      # <action under test>
      result = ...

      # Assert
      # <expected result>
      assert result == ...
  ```
- Follow Python/PEP 8 naming: test functions use lowercase `snake_case`, for example `def test_01_create_user_valid_data_succeeds():`. Keep the case number in the function name; behavior wording defaults to English unless the user requests another language or the surrounding code uses one.
- Body sections use `# Arrange`, `# Act`, and `# Assert` comments, each followed by a one-line description. Omit Arrange when there is nothing to prepare.
- Shared setup uses pytest fixtures (`@pytest.fixture` in the test module or `conftest.py`); one-off setup stays inside the test's Arrange. Repeated data creation uses a private helper (for example `make_user(...)`) with a one-line docstring.
- Assertions are explicit and concrete: exact values, collection contents, attributes, exceptions with `pytest.raises(...)`, and side effects. Do not assert only "no error".
- Use `monkeypatch`, `tmp_path`, or `mocker`/`pytest-mock` only when already available in the project. Do not add plugins without permission.
- Deterministic time: use `freezegun` (`freeze_time`) or another existing time-freezing helper only if it is already a project dependency; otherwise inject a clock/time value through fixtures or parameters. Never depend on real current time or test execution order.
- Integration tests use the project's existing fixtures for database, services, or HTTP clients. Do not provision databases/Docker or run destructive database commands without permission.
- Context: class-based tests keep the same metadata comment and number in the method name (`def test_01_...`); follow the project's existing class/module style first.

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

Default to one test per reviewed scenario. For pure input-output matrices, `@pytest.mark.parametrize` is acceptable. Keep each row's `TC-NN` traceable in `ids` and preserve the metadata/precondition format. If rows represent separate reviewed behaviors, prefer separate test functions.
