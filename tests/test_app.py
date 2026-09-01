import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "app"))

from app import app  # noqa: E402


def client():
    app.testing = True
    return app.test_client()


def test_health_endpoint_returns_ok():
    resp = client().get("/health")
    assert resp.status_code == 200
    assert resp.get_json()["status"] == "ok"


def test_index_endpoint():
    resp = client().get("/")
    assert resp.status_code == 200
    assert "message" in resp.get_json()


def test_version_endpoint_defaults_to_dev():
    resp = client().get("/version")
    assert resp.status_code == 200
    assert "version" in resp.get_json()
