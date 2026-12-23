"""API contract tests with Appwrite identity verification mocked.

Integration tests must use a dedicated Appwrite test project and PostgreSQL DB.
"""
import os
os.environ['TESTING'] = '1'

import pytest
from fastapi.testclient import TestClient
from app.core import auth
from app.main import app

client = TestClient(app)
TEST_ID = '00000000-0000-0000-0000-000000000011'

@pytest.fixture
def appwrite_auth(monkeypatch):
    identities = {
        'valid-donor-jwt': {'$id': TEST_ID, 'email': 'donor@example.test', 'name': 'Test Donor'},
        'valid-admin-jwt': {'$id': TEST_ID, 'email': 'admin@example.test', 'name': 'Test Admin'},
    }
    monkeypatch.setattr(auth, 'verify_appwrite_jwt', lambda token: identities[token])
    monkeypatch.setattr(auth, '_user_from_database', lambda user_id: {
        'id': user_id, 'role': 'donor' if user_id == TEST_ID else 'admin',
        'email': 'donor@example.test', 'name': 'Test User', 'status': 'active'
    })

def test_health():
    response = client.get('/health')
    assert response.status_code == 200
    assert response.json()['status'] == 'ok'

def test_protected_endpoint_requires_token():
    assert client.get('/api/v1/admin/hospitals').status_code == 401

def test_wrong_role_is_rejected_before_database_access(appwrite_auth):
    response = client.get('/api/v1/admin/hospitals', headers={'Authorization': 'Bearer valid-donor-jwt'})
    assert response.status_code == 403

def test_openapi_contains_core_workflow_routes():
    schema = client.get('/openapi.json').json()
    paths = schema['paths']
    assert '/api/v1/hospital/requests' in paths
    assert '/api/v1/admin/hospitals' in paths
    assert '/api/v1/admin/requests' in paths
    assert '/api/v1/donor/alerts' in paths
