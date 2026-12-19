<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

/**
 * Template: PHPUnit / Laravel Feature test.
 * Replace placeholders, keep the universal metadata + AAA format,
 * and mirror the target project's existing conventions.
 */
class <Feature>Test extends TestCase
{
    use RefreshDatabase;

    // Shared fixture properties, for example:
    // private User $admin;

    protected function setUp(): void
    {
        parent::setUp();

        // Shared setup: seed base data and resolve shared fixtures.
        // Example: $this->seed(UserSeeder::class);
        // Example: $this->admin = User::where('role', 'Admin')->firstOrFail();
    }

    /**
     * Build repeated test data.
     * Example: private function makeUser(array $overrides = []): User
     */
    // private function make<Thing>(array $overrides = []): <Model> { ... }

    /**
     * Test Case 01 - <short behavior title>
     *
     * Precondition:
     * 1. <initial condition>
     */
    public function test_01_<Action>_<Condition>_<Outcome>(): void
    {
        // Arrange
        // <short description of preparation>
        // Example: $this->actingAs($this->admin);

        // Act
        // <short description of action under test>
        $res = <action>;

        // Assert
        // <short description of expected result>
        // Example: $res->assertHasNoErrors();
        // Example: $this->assertDatabaseHas('<table>', ['<column>' => '<value>']);
    }
}
