SHELL := /usr/bin/env bash
IMAGE_NAME ?= nextgen-devops-cicd
IMAGE_TAG ?= local
GIT_SHA := $(shell git rev-parse --short HEAD 2>/dev/null || echo dev)
VENV := .venv

.PHONY: help venv lint test docker-build docker-smoke stack-up stack-down k8s-up k8s-deploy k8s-down tf-validate ci-local clean

help:
	@echo "Next-Gen DevOps CI/CD Makefile targets:"
	@echo "  make venv          - Create Python virtualenv and install dev deps"
	@echo "  make lint          - Run ruff linter and formatting check"
	@echo "  make test          - Run pytest with coverage"
	@echo "  make docker-build  - Build hardened multi-stage Docker image"
	@echo "  make docker-smoke  - Run built container and execute smoke tests"
	@echo "  make stack-up      - Start App + Prometheus + Grafana + OTel stack"
	@echo "  make stack-down    - Stop Docker Compose stack"
	@echo "  make k8s-up        - Create local multi-node kind Kubernetes cluster"
	@echo "  make k8s-deploy    - Load image into kind and deploy via Helm"
	@echo "  make k8s-down      - Delete local kind Kubernetes cluster"
	@echo "  make tf-validate   - Format-check and validate Terraform/OpenTofu IaC"
	@echo "  make ci-local      - Run full local CI pipeline (lint + test + build + smoke)"

venv:
	python3 -m venv $(VENV)
	$(VENV)/bin/pip install --upgrade pip
	$(VENV)/bin/pip install -r requirements-dev.txt

lint:
	$(VENV)/bin/ruff check app tests
	$(VENV)/bin/ruff format --check app tests

test:
	$(VENV)/bin/pytest

docker-build:
	docker build --build-arg GIT_SHA=$(GIT_SHA) -t $(IMAGE_NAME):$(IMAGE_TAG) .

docker-smoke: docker-build
	@CONTAINER_ID=$$(docker run -d -p 18000:8000 --read-only --tmpfs /tmp --cap-drop=ALL $(IMAGE_NAME):$(IMAGE_TAG)); \
	trap "docker rm -f $$CONTAINER_ID >/dev/null 2>&1 || true" EXIT; \
	bash scripts/smoke-test.sh http://127.0.0.1:18000

stack-up:
	GIT_SHA=$(GIT_SHA) docker compose up --build -d

stack-down:
	docker compose down -v

k8s-up:
	kind create cluster --name devops-lab --config k8s/kind-config.yaml

k8s-deploy: docker-build
	kind load docker-image $(IMAGE_NAME):$(IMAGE_TAG) --name devops-lab
	helm upgrade --install devops-app ./charts/devops-app \
		--namespace devops-app --create-namespace \
		-f charts/devops-app/values-dev.yaml \
		--set image.repository=$(IMAGE_NAME) \
		--set image.tag=$(IMAGE_TAG) \
		--wait

k8s-down:
	kind delete cluster --name devops-lab

tf-validate:
	cd infra/terraform && (command -v tofu || command -v terraform) | xargs -I{} sh -c '{} fmt -check -recursive && {} init -backend=false && {} validate'

ci-local: lint test docker-smoke
	@echo "==> Local CI pipeline succeeded!"

clean:
	rm -rf $(VENV) .pytest_cache .ruff_cache .coverage htmlcov
