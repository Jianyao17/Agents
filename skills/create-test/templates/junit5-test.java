// Template: JUnit 5 test.
// Replace placeholders, keep the universal metadata + AAA format,
// and mirror the target project's existing conventions.

package com.example;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

class <Feature>Test {

  @BeforeEach
  void setUp() {
    // Shared setup / reset between cases.
  }

  // Private helper / data builder, for example:
  // private User makeUser(...) { ... }

  // Test Case 01 - <short behavior title>
  //
  // Precondition:
  // 1. <initial condition>
  @Test
  @DisplayName("TC-01 - <behavior sentence>")
  void test01<Action><Condition><Outcome>() {
    // Arrange
    // <short description of preparation>

    // Act
    // <short description of the action under test>
    var result = <action>;

    // Assert
    // <short description of the expected result>
    assertEquals(<expected>, result);
  }
}
