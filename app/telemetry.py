"""Structured JSON logging, Prometheus metrics, and OpenTelemetry hooks."""

from __future__ import annotations

import json
import logging
import os
import sys
import uuid
from datetime import UTC, datetime
from typing import Any

from prometheus_client import Counter, Gauge, Histogram, Info

APP_INFO = Info("devops_app", "Build and runtime metadata for the DevOps service")
HTTP_REQUESTS_TOTAL = Counter(
    "http_requests_total",
    "Total number of HTTP requests handled",
    ["method", "path", "status"],
)
HTTP_REQUEST_DURATION_SECONDS = Histogram(
    "http_request_duration_seconds",
    "HTTP request latency in seconds",
    ["method", "path"],
    buckets=(0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1.0, 2.5, 5.0),
)
HTTP_REQUESTS_IN_PROGRESS = Gauge(
    "http_requests_in_progress",
    "Number of HTTP requests currently in progress",
    ["method"],
)
TASKS_TOTAL = Gauge(
    "devops_tasks_count",
    "Current number of tasks stored in memory",
)


class JsonFormatter(logging.Formatter):
    """Formats log records as single-line JSON for Loki/ELK/OTel log collectors."""

    def format(self, record: logging.LogRecord) -> str:
        payload: dict[str, Any] = {
            "timestamp": datetime.now(UTC).isoformat(),
            "level": record.levelname,
            "logger": record.name,
            "message": record.getMessage(),
            "service": os.getenv("SERVICE_NAME", "devops-app"),
            "env": os.getenv("APP_ENV", "local"),
        }
        extra_fields = getattr(record, "extra_fields", None)
        if isinstance(extra_fields, dict):
            payload.update(extra_fields)
        if record.exc_info:
            payload["exception"] = self.formatException(record.exc_info)
        return json.dumps(payload, default=str)


def configure_logging() -> logging.Logger:
    """Configure root JSON logger."""
    log_level = os.getenv("LOG_LEVEL", "INFO").upper()
    handler = logging.StreamHandler(sys.stdout)
    handler.setFormatter(JsonFormatter())

    logger = logging.getLogger("devops_app")
    logger.setLevel(log_level)
    logger.handlers.clear()
    logger.addHandler(handler)
    logger.propagate = False
    return logger


def generate_trace_id() -> str:
    """Generate a W3C-compatible 32-char hex trace ID when none is supplied."""
    return uuid.uuid4().hex


def init_telemetry(version: str) -> None:
    """Initialize Prometheus app metadata and optional OpenTelemetry exporter."""
    APP_INFO.info(
        {
            "version": version,
            "env": os.getenv("APP_ENV", "local"),
            "git_sha": os.getenv("GIT_SHA", "dev"),
        }
    )

    otlp_endpoint = os.getenv("OTEL_EXPORTER_OTLP_ENDPOINT", "").strip()
    if not otlp_endpoint:
        return

    try:
        from opentelemetry import trace
        from opentelemetry.exporter.otlp.proto.http.trace_exporter import (
            OTLPSpanExporter,
        )
        from opentelemetry.sdk.resources import Resource
        from opentelemetry.sdk.trace import TracerProvider
        from opentelemetry.sdk.trace.export import BatchSpanProcessor

        resource = Resource.create(
            {
                "service.name": os.getenv("SERVICE_NAME", "devops-app"),
                "service.version": version,
                "deployment.environment": os.getenv("APP_ENV", "local"),
            }
        )
        provider = TracerProvider(resource=resource)
        provider.add_span_processor(BatchSpanProcessor(OTLPSpanExporter(endpoint=otlp_endpoint)))
        trace.set_tracer_provider(provider)
    except Exception:
        # Never crash application startup if optional OTel exporter is unavailable.
        logging.getLogger("devops_app").warning(
            "OpenTelemetry OTLP exporter initialization skipped",
            extra={"extra_fields": {"otlp_endpoint": otlp_endpoint}},
        )
