// Reference template: Go testing package test.
// Keep this structure and exact code layout; replace the example domain and
// data with the reviewed plan, and mirror the target project's conventions.

package user_test

import (
	"context"
	"testing"
	"time"

	"example.com/app/internal/user"
)

// memoryRepository stores users in memory for tests.
type memoryRepository struct {
	users map[string]user.User
}

// FindByUsername returns the stored user for the username, if any.
func (r *memoryRepository) FindByUsername(username string) (*user.User, error) {
	existing, ok := r.users[username]
	if !ok {
		return nil, nil
	}
	return &existing, nil
}

// Save assigns a test ID and stores the user.
func (r *memoryRepository) Save(record user.User) (user.User, error) {
	record.ID = "user-1"
	r.users[record.Username] = record
	return record, nil
}

// fixedClock returns a fixed time for deterministic tests.
type fixedClock struct {
	now time.Time
}

// Now returns the configured time.
func (c fixedClock) Now() time.Time {
	return c.now
}

// makeInput builds repeated test data.
func makeInput(username string) user.CreateInput {
	return user.CreateInput{
		Username: username,
		Password: "password123",
		Role:     "staff",
	}
}

func TestUserService(t *testing.T) {
	repository := &memoryRepository{users: map[string]user.User{}}
	service := user.NewService(
		repository,
		fixedClock{now: time.Date(2026, time.January, 15, 9, 0, 0, 0, time.UTC)},
	)

	// Test Case 01 - Create User with Valid Data
	//
	// Precondition:
	// 1. Username "new_staff" is not registered
	t.Run("TC-01_CreateUser_ValidData_Succeeds", func(t *testing.T) {
		// Arrange
		// Prepare valid input for an unregistered username
		input := makeInput("new_staff")

		// Act
		// Create the user through the service
		result, err := service.Create(context.Background(), input)

		// Assert
		// New user is stored with a hashed password and generated ID
		if err != nil {
			t.Fatalf("create user: %v", err)
		}
		saved, err := repository.FindByUsername("new_staff")
		if err != nil {
			t.Fatalf("find saved user: %v", err)
		}
		if saved == nil {
			t.Fatalf("expected saved user, got nil")
		}
		if result.ID != "user-1" || saved.ID != result.ID {
			t.Errorf("got id %q, want %q", result.ID, "user-1")
		}
		if saved.Role != "staff" {
			t.Errorf("got role %q, want %q", saved.Role, "staff")
		}
		if saved.PasswordHash != "hashed:password123" {
			t.Errorf("got password hash %q, want %q", saved.PasswordHash, "hashed:password123")
		}
		if !saved.CreatedAt.Equal(time.Date(2026, time.January, 15, 9, 0, 0, 0, time.UTC)) {
			t.Errorf("got created_at %v, want fixed time", saved.CreatedAt)
		}
	})
}
