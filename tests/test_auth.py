from unittest.mock import MagicMock, patch

import pytest
from fastapi.testclient import TestClient

from app.core.database import get_db
from app.main import app


@pytest.fixture
def client():
    mock_db = MagicMock()

    app.dependency_overrides[get_db] = lambda: mock_db

    with TestClient(app) as test_client:
        yield test_client, mock_db

    app.dependency_overrides.clear()


def test_signup_success(client):
    test_client, mock_db = client

    mock_db.scalar.return_value = None

    mock_db.add.side_effect = lambda user: setattr(user, "id", 1)

    with patch(
        "app.database.modules.users.customer.service.hash_password",
        return_value="hashed_password",
    ):
        response = test_client.post(
            "/api/v1/auth/signup",
            json={
                "name": "Test User",
                "email": "test@example.com",
                "password": "TestPassword123",
            },
        )

    assert response.status_code == 201
    assert response.json() == {
        "id": 1,
        "message": "Account created successfull",
    }

    mock_db.add.assert_called_once()
    mock_db.commit.assert_called_once()


def test_signup_duplicate_email(client):
    test_client, mock_db = client

    mock_db.scalar.return_value = MagicMock()

    response = test_client.post(
        "/api/v1/auth/signup",
        json={
            "name": "Test User",
            "email": "test@example.com",
            "password": "TestPassword123",
        },
    )

    assert response.status_code == 409
    assert "already exists" in response.json()["detail"]

    mock_db.add.assert_not_called()
    mock_db.commit.assert_not_called()


def test_signup_invalid_email(client):
    test_client, mock_db = client

    response = test_client.post(
        "/api/v1/auth/signup",
        json={
            "name": "Test User",
            "email": "invalid-email",
            "password": "TestPassword123",
        },
    )

    assert response.status_code == 422
    mock_db.add.assert_not_called()


def test_signup_missing_name(client):
    test_client, mock_db = client

    response = test_client.post(
        "/api/v1/auth/signup",
        json={
            "email": "test@example.com",
            "password": "TestPassword123",
        },
    )

    assert response.status_code == 422
    mock_db.add.assert_not_called()


def test_signup_missing_password(client):
    test_client, mock_db = client

    response = test_client.post(
        "/api/v1/auth/signup",
        json={
            "name": "Test User",
            "email": "test@example.com",
        },
    )

    assert response.status_code == 422
    mock_db.add.assert_not_called()
