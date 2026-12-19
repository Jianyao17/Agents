// Reference template: JUnit 5 test.
// Keep this structure and exact code layout; replace the example domain and
// data with the reviewed plan, and mirror the target project's conventions.

package com.example.users;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.HashMap;
import java.util.Map;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

class UserServiceTest {
    private static final Instant FIXED_TIME = Instant.parse("2026-01-15T09:00:00Z");

    private InMemoryUserRepository repository;
    private UserService service;

    /** Prepare shared repository and service fixtures. */
    @BeforeEach
    void setUp() {
        repository = new InMemoryUserRepository();
        Clock clock = Clock.fixed(FIXED_TIME, ZoneOffset.UTC);
        service = new UserService(repository, clock);
    }

    /** Build repeated test data. */
    private CreateUserInput makeInput(String username) {
        return new CreateUserInput(username, "password123", "staff");
    }

    /** Keep users in memory for tests. */
    private static final class InMemoryUserRepository implements UserRepository {
        private final Map<String, User> users = new HashMap<>();

        /** Return the stored user for the username, if any. */
        @Override
        public Optional<User> findByUsername(String username) {
            return Optional.ofNullable(users.get(username));
        }

        /** Assign a test ID and store the user. */
        @Override
        public User save(User user) {
            User stored = new User("user-1", user.username(), user.passwordHash(), user.role());
            users.put(stored.username(), stored);
            return stored;
        }
    }

    // Test Case 01 - Create User with Valid Data
    //
    // Precondition:
    // 1. Username "new_staff" is not registered
    @Test
    @DisplayName("TC-01 - Create user with valid data succeeds")
    void test_01_CreateUser_ValidData_Succeeds() {
        // Arrange
        // Prepare valid input for an unregistered username
        CreateUserInput input = makeInput("new_staff");

        // Act
        // Create the user through the service
        User result = service.create(input);

        // Assert
        // New user is stored with a hashed password and fixed creation time
        var saved = repository.findByUsername("new_staff");
        assertTrue(saved.isPresent());
        User stored = saved.orElseThrow();
        assertEquals("user-1", result.id());
        assertEquals(result.id(), stored.id());
        assertEquals("staff", stored.role());
        assertEquals("hashed:password123", stored.passwordHash());
        assertEquals(FIXED_TIME, stored.createdAt());
    }
}
