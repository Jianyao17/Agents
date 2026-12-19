// Template: Vitest test. Replace placeholders, keep the universal
// metadata + AAA format, and mirror the target project's conventions.

import { beforeEach, describe, expect, it, vi } from 'vitest';

describe('<Feature>', () => {
  // Shared fixture values, for example:
  // let admin: User;

  beforeEach(() => {
    // Shared setup / reset between cases.
    vi.clearAllMocks();
  });

  // Private helper / data builder, for example:
  // function makeUser(overrides: Partial<User> = {}): User { ... }

  // Test Case 01 - <short behavior title>
  //
  // Precondition:
  // 1. <initial condition>
  it('TC-01 - <behavior sentence>', () => {
    // Arrange
    // <short description of preparation>

    // Act
    // <short description of the action under test>
    const res = <action>;

    // Assert
    // <short description of the expected result>
    expect(res).toBe(<expected>);
  });
});
