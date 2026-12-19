"""Template: pytest test.

Replace placeholders, keep the universal metadata + AAA format,
and mirror the target project's existing conventions.
"""

import pytest


# Shared fixtures may live in conftest.py or this module, for example:
# @pytest.fixture
# def admin_user():
#     ...


def make_<thing>(...):
    """Build repeated test data."""
    ...


# Test Case 01 - <short behavior title>
#
# Precondition:
# 1. <initial condition>
def test_01_<action>_<condition>_<outcome>():
    # Arrange
    # <short description of preparation>
    ...

    # Act
    # <short description of the action under test>
    result = ...

    # Assert
    # <short description of the expected result>
    assert result == ...
