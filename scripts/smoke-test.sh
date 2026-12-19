#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${1:-http://127.0.0.1:8000}"
RETRIES="${SMOKE_RETRIES:-20}"

echo "==> Running smoke tests against ${BASE_URL}"

for i in $(seq 1 "${RETRIES}"); do
  if curl -fsS "${BASE_URL}/healthz" >/dev/null 2>&1; then
    break
  fi
  if [[ "$i" -eq "${RETRIES}" ]]; then
    echo "ERROR: ${BASE_URL}/healthz did not become healthy in time" >&2
    exit 1
  fi
  sleep 1
done

echo "  [1/5] Checking /healthz and /readyz..."
curl -fsS "${BASE_URL}/healthz" | grep -q '"alive"'
curl -fsS "${BASE_URL}/readyz" | grep -q '"ready"'

echo "  [2/5] Checking root metadata + x-trace-id header..."
curl -fsSi "${BASE_URL}/" | grep -iq 'x-trace-id:'

echo "  [3/5] Creating task via POST /api/v1/tasks..."
TASK_JSON="$(curl -fsS -X POST "${BASE_URL}/api/v1/tasks" \
  -H "Content-Type: application/json" \
  -d '{"title":"Smoke test task","owner":"ci-runner","priority":"high"}')"
TASK_ID="$(echo "${TASK_JSON}" | python3 -c 'import json,sys; print(json.load(sys.stdin)["id"])')"
echo "        Created task id=${TASK_ID}"

echo "  [4/5] Updating and deleting task id=${TASK_ID}..."
curl -fsS -X PATCH "${BASE_URL}/api/v1/tasks/${TASK_ID}" \
  -H "Content-Type: application/json" \
  -d '{"status":"completed"}' | grep -q '"completed"'
curl -fsS -X DELETE "${BASE_URL}/api/v1/tasks/${TASK_ID}" >/dev/null

echo "  [5/5] Verifying Prometheus /metrics scrape..."
curl -fsS "${BASE_URL}/metrics" | grep -q 'http_requests_total'

echo "==> All smoke tests passed!"
