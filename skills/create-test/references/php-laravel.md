# PHP / Laravel — PHPUnit, Pest, Livewire

Load this reference for PHP/Laravel projects.

## Detection and runner

- Manifests/config: `composer.json`, `phpunit.xml` or `phpunit.xml.dist`, `tests/Unit/`, `tests/Feature/`.
- Inspect existing tests for base class (`Tests\TestCase` vs `PHPUnit\Framework\TestCase`), traits (`RefreshDatabase`), seeders, helpers, and assertion style.
- Targeted commands:
  - PHPUnit: `vendor/bin/phpunit --filter=UsersTest` (or `vendor/bin/phpunit tests/Feature/UsersTest.php`)
  - Laravel wrapper, if used by the project: `php artisan test --filter=UsersTest`
  - Pest, if used by the project: `vendor/bin/pest --filter=UsersTest`
- If the runner is missing, propose the project-appropriate command (for example `composer require --dev phpunit/phpunit`) and ask permission. Never install automatically and never edit `composer.json`, lockfiles, or `phpunit.xml` without consent.

## Conventions

Typical Laravel project context: PHP 8.3, Laravel 13, Livewire 3, PHPUnit 12, SQLite in-memory via `phpunit.xml`, seeders in `database/seeders/`. Always mirror what the target project actually uses.

- **Feature / Integration tests** live under `tests/Feature/`, extend `Tests\TestCase`, and use `RefreshDatabase`.
- **Unit tests** live under `tests/Unit/` and extend the same base class the project uses for unit tests.
- Test methods declare `: void`, for example:
  ```php
  public function test_01_CreateUser_ValidData_Succeeds(): void
  ```
- Method naming follows the project's convention. A common Laravel/PHPUnit form is `test_NN_<Action>_<Condition>_<Outcome>` with `_` separators and PascalCase segments, ending with `_Succeeds` / `_Fails`; mirror existing tests if they use another style. Behavior wording defaults to English unless the user requests another language or the code/tests use one.
- **Pest projects** keep the universal layout, metadata comment, preconditions, and AAA sections, with `TC-NN` visible in the title:
  ```php
  // Test Case 01 - Create user with valid data
  //
  // Precondition:
  // 1. Logged in as Admin
  test('TC-01 - Create user with valid data succeeds', function () {
      // Arrange
      // ...
  });
  ```
  Use `uses(RefreshDatabase::class);` or the project's existing Pest setup.
- Use the metadata docblock from `SKILL.md`. If a display title is needed, use PHPUnit attributes such as `#[TestDox('...')]`; do not rely on deprecated docblock annotations for framework metadata.
- Shared setup belongs in `setUp()`: call `parent::setUp()`, seed base data with `$this->seed(UserSeeder::class)`, and resolve typed fixture properties such as `private User $admin;`.
- Repeated data creation uses a private helper/builder, for example `private function makeUser(array $overrides = []): User` with a one-line docblock.
- **Livewire**: use `Livewire::test(Component::class)`, chain `->set(...)` and `->call(...)`, store the result in `$res`, then chain assertions such as `assertHasNoErrors()`, `assertHasErrors([...])`, `assertDispatched('notify')`, and `assertSet(...)`.
- **HTTP**: store the response in `$res`, for example `$this->actingAs($this->admin)->post(...)`; assert redirects, session state, validation errors, and database state explicitly.
- **Database assertions**: use concrete checks such as `assertDatabaseHas`, `assertDatabaseCount`, `assertDatabaseMissing`, `assertSame`, and `Hash::check` for hashed values. Refresh/reload a mutated model before asserting.
- **Deterministic time**: use `$this->travelTo(Carbon::parse('2026-01-15 10:00:00'))` or the project's existing `Carbon::parse(...)` / time-travel pattern. Never depend on real current time or test order.
- **Side effects**: assert dispatched events or notifications (`Event::fake()`, `Notification::fake()`, or Livewire's `assertDispatched`) when the scenario expects them.

Do not run destructive database commands (`migrate:fresh`, `db:wipe`, and similar). Rely on the project's existing test database configuration.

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

Default to one test per reviewed scenario. For pure input-output matrices (for example validation rules with many input combinations), PHPUnit data providers or Pest datasets are acceptable. Keep each data set's `TC-NN` traceable in its key or name and preserve the metadata/precondition format. If rows represent separate reviewed behaviors, prefer separate test methods.

## Example review output

```markdown
## Test Plan — User Management

- Target: `app/Http/Controllers/Admin/UserController.php`
- Stack: PHP 8.3 · Laravel 13 · Livewire 3 · PHPUnit 12
- Level: Integration (Livewire)
- Runner: `vendor/bin/phpunit` (ready)
- Goal: `tests/Feature/UsersTest.php`
- Count: 3 new cases (0 Unit, 3 Integration)

### Integration (3)

#### TC-01 · Integration · `tests/Feature/UsersTest.php`
**Add user with valid data**
- Precondition: Admin is logged in; username `new_staff` is not registered
- Action: Submit the add-user form with valid username, password, phone number, and role
- Expected: User is saved with role `Staff-In` and matching phone number; password is hashed; success notification appears; user count increases by 1

#### TC-02 · Integration · `tests/Feature/UsersTest.php`
**Add user with empty data is rejected**
- Precondition: Admin is logged in
- Action: Submit the add-user form with all fields empty
- Expected: `required` errors on username, password, phone number, and role; user count does not change

#### TC-03 · Integration · `tests/Feature/UsersTest.php`
**Add user with duplicate username is rejected**
- Precondition: Admin is logged in; username `admin` is already registered
- Action: Submit the add-user form with username `admin`
- Expected: `unique` error on username; user count does not change
```

## Concrete example (trimmed)

`tests/Feature/UsersTest.php`:

```php
<?php

namespace Tests\Feature;

use App\Http\Controllers\Admin\UserController;
use App\Models\User;
use Database\Seeders\UserSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Livewire\Livewire;
use Tests\TestCase;

class UsersTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(UserSeeder::class);
        $this->admin = User::where('role', 'Admin')->firstOrFail();
    }

    /**
     * Test Case 01 - Create User with Valid Data
     *
     * Precondition:
     * 1. Logged in as Admin
     * 2. No user with username "new_staff" exists in the database
     */
    public function test_01_CreateUser_ValidData_Succeeds(): void
    {
        // Arrange
        // Log in as Admin
        $this->actingAs($this->admin);

        // Act
        // Submit the add-user form with valid data
        $res = Livewire::test(UserController::class)
            ->set('username', 'new_staff')
            ->set('password', 'password123')
            ->set('no_telp', '081234567890')
            ->set('role', 'Staff-In')
            ->call('store');

        // Assert
        // User is saved with the correct data and hashed password
        $res->assertHasNoErrors()
            ->assertDispatched('notify')
            ->assertSet('username', '');

        $user = User::where('username', 'new_staff')->firstOrFail();

        $this->assertSame('Staff-In', $user->role);
        $this->assertSame('081234567890', $user->no_telp);
        $this->assertTrue(Hash::check('password123', $user->password));
        $this->assertDatabaseCount('users', 5);
    }

    /**
     * Test Case 02 - Create User with Empty Data
     *
     * Precondition:
     * 1. Logged in as Admin
     */
    public function test_02_CreateUser_EmptyData_Fails(): void
    {
        // Arrange
        // Log in as Admin
        $this->actingAs($this->admin);

        // Act
        // Submit the add-user form with all fields empty
        $res = Livewire::test(UserController::class)
            ->set('username', '')
            ->set('password', '')
            ->set('no_telp', '')
            ->set('role', '')
            ->call('store');

        // Assert
        // Every field returns a required error and no user is created
        $res->assertHasErrors([
            'username' => 'required',
            'password' => 'required',
            'no_telp' => 'required',
            'role' => 'required',
        ]);

        $this->assertDatabaseCount('users', 4);
    }
}
```
