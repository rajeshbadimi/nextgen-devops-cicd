"""Unit and integration tests for the Next-Gen DevOps FastAPI microservice."""

from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from app.main import app, reset_store


@pytest.fixture(autouse=True)
def clean_state():
    reset_store()
    yield
    reset_store()


@pytest.fixture()
def client() -> TestClient:
    with TestClient(app) as test_client:
        yield test_client


def test_root_returns_metadata(client: TestClient) -> None:
    response = client.get("/")
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "operational"
    assert "version" in body
    assert "x-trace-id" in response.headers


def test_health_and_readiness_probes(client: TestClient) -> None:
    assert client.get("/healthz").json() == {"status": "alive"}
    assert client.get("/readyz").json() == {"status": "ready"}


def test_trace_id_propagates_from_header(client: TestClient) -> None:
    custom_trace = "0123456789abcdef0123456789abcdef"
    response = client.get("/", headers={"x-trace-id": custom_trace})
    assert response.status_code == 200
    assert response.headers["x-trace-id"] == custom_trace


def test_task_crud_lifecycle(client: TestClient) -> None:
    # Create
    create_resp = client.post(
        "/api/v1/tasks",
        json={"title": "Configure ArgoCD GitOps", "owner": "sre", "priority": "high"},
    )
    assert create_resp.status_code == 201
    created = create_resp.json()
    task_id = created["id"]
    assert created["status"] == "pending"
    assert created["priority"] == "high"

    # List
    list_resp = client.get("/api/v1/tasks")
    assert list_resp.status_code == 200
    assert len(list_resp.json()) == 1

    # Update
    patch_resp = client.patch(f"/api/v1/tasks/{task_id}", json={"status": "completed"})
    assert patch_resp.status_code == 200
    assert patch_resp.json()["status"] == "completed"

    # Delete
    delete_resp = client.delete(f"/api/v1/tasks/{task_id}")
    assert delete_resp.status_code == 204
    assert client.get("/api/v1/tasks").json() == []


def test_missing_task_returns_404(client: TestClient) -> None:
    assert (
        client.patch("/api/v1/tasks/nonexistent", json={"status": "completed"}).status_code == 404
    )
    assert client.delete("/api/v1/tasks/nonexistent").status_code == 404


def test_prometheus_metrics_endpoint(client: TestClient) -> None:
    client.get("/")
    metrics_resp = client.get("/metrics")
    assert metrics_resp.status_code == 200
    assert "http_requests_total" in metrics_resp.text
    assert "http_request_duration_seconds" in metrics_resp.text
    assert "devops_tasks_count" in metrics_resp.text
