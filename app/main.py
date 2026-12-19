"""FastAPI microservice for the end-to-end Next-Gen DevOps CI/CD pipeline."""

from __future__ import annotations

import os
import time
import uuid
from contextlib import asynccontextmanager
from datetime import UTC, datetime
from typing import Literal

from fastapi import FastAPI, HTTPException, Request, Response, status
from prometheus_client import CONTENT_TYPE_LATEST, generate_latest
from pydantic import BaseModel, Field

from app import __version__
from app.telemetry import (
    HTTP_REQUEST_DURATION_SECONDS,
    HTTP_REQUESTS_IN_PROGRESS,
    HTTP_REQUESTS_TOTAL,
    TASKS_TOTAL,
    configure_logging,
    generate_trace_id,
    init_telemetry,
)

logger = configure_logging()

TaskStatus = Literal["pending", "in_progress", "completed"]


class TaskCreate(BaseModel):
    title: str = Field(..., min_length=1, max_length=120)
    owner: str = Field(default="devops-team", min_length=1, max_length=60)
    priority: Literal["low", "medium", "high"] = "medium"


class TaskUpdate(BaseModel):
    status: TaskStatus


class Task(BaseModel):
    id: str
    title: str
    owner: str
    priority: Literal["low", "medium", "high"]
    status: TaskStatus
    created_at: str


_TASKS: dict[str, Task] = {}
_APP_READY = True


def reset_store() -> None:
    """Reset in-memory task store (used in tests)."""
    _TASKS.clear()
    TASKS_TOTAL.set(0)


@asynccontextmanager
async def lifespan(_app: FastAPI):
    init_telemetry(__version__)
    TASKS_TOTAL.set(len(_TASKS))
    logger.info(
        "Service starting",
        extra={"extra_fields": {"version": __version__, "git_sha": os.getenv("GIT_SHA", "dev")}},
    )
    yield
    logger.info("Service shutting down gracefully")


app = FastAPI(
    title="Next-Gen DevOps Reference API",
    version=__version__,
    description="Cloud-native microservice wired for CI/CD, Kubernetes, GitOps, and OpenTelemetry.",
    lifespan=lifespan,
)


@app.middleware("http")
async def observability_middleware(request: Request, call_next):
    """Attach trace headers, record Prometheus RED metrics, and emit JSON access logs."""
    method = request.method
    path = request.url.path
    trace_id = request.headers.get("x-trace-id") or generate_trace_id()
    start = time.perf_counter()

    HTTP_REQUESTS_IN_PROGRESS.labels(method=method).inc()
    status_code = 500
    try:
        response = await call_next(request)
        status_code = response.status_code
        response.headers["x-trace-id"] = trace_id
        return response
    finally:
        duration = time.perf_counter() - start
        HTTP_REQUESTS_IN_PROGRESS.labels(method=method).dec()
        if path != "/metrics":
            HTTP_REQUESTS_TOTAL.labels(method=method, path=path, status=str(status_code)).inc()
            HTTP_REQUEST_DURATION_SECONDS.labels(method=method, path=path).observe(duration)
            logger.info(
                "http_request",
                extra={
                    "extra_fields": {
                        "trace_id": trace_id,
                        "method": method,
                        "path": path,
                        "status_code": status_code,
                        "latency_ms": round(duration * 1000, 2),
                    }
                },
            )


@app.get("/")
def root() -> dict[str, str]:
    return {
        "service": os.getenv("SERVICE_NAME", "devops-app"),
        "version": __version__,
        "env": os.getenv("APP_ENV", "local"),
        "git_sha": os.getenv("GIT_SHA", "dev"),
        "status": "operational",
    }


@app.get("/healthz")
def liveness() -> dict[str, str]:
    """Kubernetes liveness probe endpoint."""
    return {"status": "alive"}


@app.get("/readyz")
def readiness() -> dict[str, str]:
    """Kubernetes readiness probe endpoint."""
    if not _APP_READY:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Service not ready",
        )
    return {"status": "ready"}


@app.get("/metrics")
def metrics() -> Response:
    """Prometheus scrape endpoint."""
    return Response(content=generate_latest(), media_type=CONTENT_TYPE_LATEST)


@app.get("/api/v1/tasks", response_model=list[Task])
def list_tasks() -> list[Task]:
    return list(_TASKS.values())


@app.post("/api/v1/tasks", response_model=Task, status_code=status.HTTP_201_CREATED)
def create_task(payload: TaskCreate) -> Task:
    task = Task(
        id=str(uuid.uuid4())[:8],
        title=payload.title,
        owner=payload.owner,
        priority=payload.priority,
        status="pending",
        created_at=datetime.now(UTC).isoformat(),
    )
    _TASKS[task.id] = task
    TASKS_TOTAL.set(len(_TASKS))
    return task


@app.patch("/api/v1/tasks/{task_id}", response_model=Task)
def update_task(task_id: str, payload: TaskUpdate) -> Task:
    existing = _TASKS.get(task_id)
    if existing is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Task not found")
    updated = existing.model_copy(update={"status": payload.status})
    _TASKS[task_id] = updated
    return updated


@app.delete("/api/v1/tasks/{task_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_task(task_id: str) -> Response:
    if task_id not in _TASKS:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Task not found")
    del _TASKS[task_id]
    TASKS_TOTAL.set(len(_TASKS))
    return Response(status_code=status.HTTP_204_NO_CONTENT)
