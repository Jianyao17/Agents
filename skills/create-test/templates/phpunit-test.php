<?php

namespace Tests\Feature;

use App\Models\User;
use Database\Seeders\UserSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

/**
 * Reference template: Laravel Feature test.
 * Keep this structure; replace example domain and data with the reviewed plan,
 * and mirror the target project's existing conventions.
 */
class UsersTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    /** Prepare shared fixtures before each test. */
    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(UserSeeder::class);
        $this->admin = User::where('role', 'Admin')->firstOrFail();
    }

    /** Build repeated test data. */
    private function makeUser(array $overrides = []): User
    {
        return User::factory()->create($overrides);
    }

    /**
     * Test Case 01 - Create User with Valid Data
     *
     * Precondition:
     * 1. Logged in as Admin
     * 2. Another user "existing_staff" already exists
     * 3. Username "new_staff" is not registered
     */
    public function test_01_CreateUser_ValidData_Succeeds(): void
    {
        // Arrange
        // Log in as Admin, create an existing user, and record the user count
        $this->actingAs($this->admin);
        $this->makeUser(['username' => 'existing_staff']);
        $countBefore = User::count();

        // Act
        // Submit the add-user form with valid data
        $res = $this->post('/admin/users', [
            'username' => 'new_staff',
            'password' => 'password123',
            'no_telp' => '081234567890',
            'role' => 'Staff-In',
        ]);

        // Assert
        // New user is stored correctly while the existing user remains
        $res->assertRedirect('/admin/users')
            ->assertSessionHasNoErrors();

        $user = User::where('username', 'new_staff')->firstOrFail();

        $this->assertSame('Staff-In', $user->role);
        $this->assertSame('081234567890', $user->no_telp);
        $this->assertTrue(Hash::check('password123', $user->password));
        $this->assertSame($countBefore + 1, User::count());
        $this->assertDatabaseHas('users', ['username' => 'existing_staff']);
    }
}
