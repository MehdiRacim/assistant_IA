from fastapi.testclient import TestClient

from src.api import main

client = TestClient(main.app)


def test_health():
    response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_health_db_sans_configuration(monkeypatch):
    monkeypatch.setattr(main.settings, "database_url", None)
    response = client.get("/health/db")
    assert response.status_code == 503
