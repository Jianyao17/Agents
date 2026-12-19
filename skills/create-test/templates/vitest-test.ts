// Reference template: Vitest / Jest test (shown with Vitest).
// Keep this structure and exact code layout; replace the example domain and
// data with the reviewed plan, and mirror the target project's conventions.

import { beforeEach, describe, expect, it, vi } from 'vitest';
import { UserService, type CreateUserInput, type UserRepository } from '../src/users/UserService';

describe('UserService', () => {
  let repository: {
    findByUsername: ReturnType<typeof vi.fn>;
    save: ReturnType<typeof vi.fn>;
  };
  let service: UserService;

  /** Reset mocks and rebuild the service before each case. */
  beforeEach(() => {
    repository = {
      findByUsername: vi.fn().mockResolvedValue(null),
      save: vi.fn(),
    };
    service = new UserService(repository as unknown as UserRepository);
  });

  /** Build repeated test data. */
  function makeInput(overrides: Partial<CreateUserInput> = {}): CreateUserInput {
    return {
      username: 'new_staff',
      password: 'password123',
      role: 'staff',
      ...overrides,
    };
  }

  // Test Case 01 - Create User with Valid Data
  //
  // Precondition:
  // 1. Username "new_staff" is not registered
  it('TC-01 - Create user with valid data succeeds', async () => {
    // Arrange
    // Prepare valid input and a repository without "new_staff"
    const input = makeInput();
    repository.findByUsername.mockResolvedValue(null);
    repository.save.mockImplementation(async (user) => ({ id: 'user-1', ...user }));

    // Act
    // Create the user through the service
    const result = await service.create(input);

    // Assert
    // New user is saved with a hashed password and returned with an ID
    expect(repository.findByUsername).toHaveBeenCalledWith('new_staff');
    expect(repository.save).toHaveBeenCalledWith(
      expect.objectContaining({
        username: 'new_staff',
        passwordHash: 'hashed:password123',
        role: 'staff',
      }),
    );
    expect(result).toEqual({
      id: 'user-1',
      username: 'new_staff',
      role: 'staff',
    });
  });
});
