// Template: Go testing package test.
// Replace placeholders, keep the universal metadata + AAA format,
// and mirror the target project's existing conventions.

package feature_test

import "testing"

// Test Case 01 - <short behavior title>
//
// Precondition:
// 1. <initial condition>
func Test<Feature>(t *testing.T) {
	t.Run("TC-01_<Action>_<Condition>_<Outcome>", func(t *testing.T) {
		// Arrange
		// <short description of preparation>

		// Act
		// <short description of the action under test>
		result := <action>

		// Assert
		// <short description of the expected result>
		if result != <expected> {
			t.Errorf("got %v, want %v", result, <expected>)
		}
	})
}
