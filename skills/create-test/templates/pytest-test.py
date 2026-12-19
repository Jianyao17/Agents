"""Reference template: pytest test.

Keep this structure and exact code layout; replace the example domain and
data with the reviewed plan, and mirror the target project's conventions.
"""

from datetime import UTC, datetime
import pytest

from app.clock import FixedClock
from app.users import InMemoryUserRepository, UserService


@pytest.fixture
def clock():
    """Provide a fixed clock for deterministic tests."""
    return FixedClock(datetime(2026, 1, 15, 9, 0, tzinfo=UTC))


@pytest.fixture
def repository():
    """Provide an empty in-memory user repository."""
    return InMemoryUserRepository()


@pytest.fixture
def service(repository, clock):
    """Build the user service with test doubles."""
    return UserService(repository, clock)


def make_input(username="new_staff"):
    """Build repeated test data."""
    return {
        "username": username,
        "password": "password123",
        "role": "staff",
    }


# Test Case 01 - Create User with Valid Data
#
# Precondition:
# 1. Username "new_staff" is not registered
def test_01_create_user_valid_data_succeeds(service, repository):

    # Arrange
    # Prepare valid input for an unregistered username
    data = make_input()

    # Act
    # Create the user through the service
    result = service.create(data)

    # Assert
    # New user is stored with a hashed password and fixed creation time
    saved = repository.find_by_username("new_staff")
    assert saved is not None
    assert saved.id == result.id == "user-1"
    assert saved.role == "staff"
    assert saved.password_hash == "hashed:password123"
    assert saved.created_at == datetime(2026, 1, 15, 9, 0, tzinfo=UTC)
