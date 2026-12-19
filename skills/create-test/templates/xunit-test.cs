// Reference template: xUnit test for a C# / .NET project.
// Keep this structure and exact code layout; replace the example domain and
// data with the reviewed plan, and mirror the target project's conventions.

using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Example.Users;
using Xunit;

namespace Example.Users.Tests;

public class UserServiceTest
{
    private static readonly DateTimeOffset FixedTime = new(2026, 1, 15, 9, 0, 0, TimeSpan.Zero);

    private readonly InMemoryUserRepository _repository;
    private readonly UserService _service;

    /** Prepare shared repository and service fixtures. */
    public UserServiceTest()
    {
        _repository = new InMemoryUserRepository();
        _service = new UserService(_repository, new FixedTimeProvider(FixedTime));
    }

    /** Build repeated test data. */
    private static CreateUserInput MakeInput(string username)
    {
        return new CreateUserInput(username, "password123", "staff");
    }

    /** Keep users in memory for tests. */
    private sealed class InMemoryUserRepository : IUserRepository
    {
        private readonly Dictionary<string, User> _users = new();

        /** Return the stored user for the username, if any. */
        public Task<User?> FindByUsernameAsync(string username)
        {
            User? existing = _users.TryGetValue(username, out User? user) ? user : null;
            return Task.FromResult(existing);
        }

        /** Assign a test ID and store the user. */
        public Task<User> SaveAsync(User user)
        {
            var stored = new User("user-1", user.Username, user.PasswordHash, user.Role, user.CreatedAt);
            _users[stored.Username] = stored;
            return Task.FromResult(stored);
        }
    }

    /** Return a fixed time for deterministic tests. */
    private sealed class FixedTimeProvider : TimeProvider
    {
        private readonly DateTimeOffset _now;

        /** Store the fixed time used by the provider. */
        public FixedTimeProvider(DateTimeOffset now)
        {
            _now = now;
        }

        /** Return the configured fixed time. */
        public override DateTimeOffset GetUtcNow()
        {
            return _now;
        }
    }

    // Test Case 01 - Create User with Valid Data
    //
    // Precondition:
    // 1. Username "new_staff" is not registered
    [Fact]
    public async Task test_01_CreateUser_ValidData_Succeeds()
    {
        // Arrange
        // Prepare valid input for an unregistered username
        CreateUserInput input = MakeInput("new_staff");

        // Act
        // Create the user through the service
        User result = await _service.CreateAsync(input);

        // Assert
        // New user is stored with a hashed password and fixed creation time
        User? saved = await _repository.FindByUsernameAsync("new_staff");
        Assert.NotNull(saved);
        Assert.Equal("user-1", result.Id);
        Assert.Equal(result.Id, saved!.Id);
        Assert.Equal("staff", saved.Role);
        Assert.Equal("hashed:password123", saved.PasswordHash);
        Assert.Equal(FixedTime, saved.CreatedAt);
    }
}
