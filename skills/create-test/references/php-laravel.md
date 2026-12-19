# PHP / Laravel — PHPUnit, Pest, Livewire

Load when: testing a PHP/Laravel project with PHPUnit, Pest, or Livewire.
Template: `templates/phpunit-test.php`

## Detection and runner

- Manifests/config: `composer.json`, `phpunit.xml`/`phpunit.xml.dist`, `tests/Unit/`, `tests/Feature/`.
- Inspect existing tests for base class (`Tests\TestCase` vs PHPUnit's base), `RefreshDatabase`, seeders, fixtures, helpers, and assertion style.
- Targeted commands: `vendor/bin/phpunit --filter=UsersTest`; `php artisan test --filter=UsersTest` if used; `vendor/bin/pest --filter=UsersTest` if Pest.
- Missing runner: propose the project-appropriate command (for example `composer require --dev phpunit/phpunit`) and ask; never install or edit `composer.json`, lockfiles, or `phpunit.xml` without consent.

## File layout and naming

- Feature/Integration tests live in `tests/Feature/`, extend `Tests\TestCase`, and use `RefreshDatabase`; Unit tests live in `tests/Unit/` and use the project's unit base class.
- Mirror existing naming; a common PHPUnit/Laravel form is `test_01_CreateUser_ValidData_Succeeds()` (two-digit case number, `_`-separated PascalCase segments, outcome `_Succeeds`/`_Fails`).
- Pest keeps `TC-NN` visible in the test title, e.g. `test('TC-01 - Create user with valid data succeeds', ...)`.
- Test methods declare `: void`; start each case with the standard `/** ... */` metadata docblock and Arrange/Act/Assert comment sections.
- Use `#[TestDox('...')]` if a display title is needed; do not use deprecated docblock annotations for framework metadata.

## Setup, fixtures, and helpers

- Shared setup in `setUp()`: call `parent::setUp()`, seed base data (e.g. `$this->seed(UserSeeder::class)`), and resolve typed fixture properties.
- One-off setup stays inside that case's Arrange. Repeated data creation uses private helpers/builders, e.g. `makeUser()`, `userWithRole()`.
- Give every helper function/method a simple one-line docblock describing its purpose.

## Assertions and determinism

- Livewire: `$res = Livewire::test(Component::class)->set(...)->call(...)`, then chain `assertHasNoErrors()`, `assertHasErrors([...])`, `assertDispatched()`, `assertSet()`.
- HTTP: store the response in `$res` (e.g. `$this->actingAs($admin)->post(...)`); assert redirects, session state, validation errors, and database state.
- Assert concrete state: exact values with `assertSame`, `Hash::check`, and `assertDatabaseHas/Count/Missing`; refresh mutated models before asserting.
- Side effects: assert events/notifications with existing fakes or Livewire assertions when the scenario expects them.
- Determinism: freeze time in Arrange with `$this->travelTo(Carbon::parse(...))` or the project's time-control pattern; never depend on real time or test order.

## Integration notes

- Use the project's existing test database/config (e.g. SQLite in-memory or TestCase setup); do not provision databases/Docker or add dependencies without permission.
- Never run destructive commands such as `migrate:fresh` or `db:wipe`; do not touch production environments.

## Format mapping

| Aspect | PHPUnit |
| --- | --- |
| Group | class |
| Case | `test_...(): void` method |
| Setup | `setUp()` / fixtures |
| Assertion | `$this->assert...()` |
| Human title | method name / `#[TestDox]` |
| Comment metadata | `/** ... */` |

## Parameterized tests

- Default to one test per reviewed scenario. For pure input-output matrices, PHPUnit data providers or Pest datasets are acceptable.
- Keep each data set's `TC-NN` traceable in its key/name and preserve metadata/precondition format; separate reviewed behaviors should stay separate methods.
