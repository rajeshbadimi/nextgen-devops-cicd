# Next-Gen End-to-End DevOps CI/CD Lab

A hands-on, job-ready Linux + Cloud-Native DevOps repository that mirrors modern daily DevOps engineering—from local Linux automation and hardened containers to multi-platform CI/CD, supply-chain security (SBOM + SLSA provenance), Kubernetes/Helm, GitOps (Argo CD), Infrastructure as Code (OpenTofu/Terraform), and full RED observability (Prometheus, Grafana, OpenTelemetry).

## Architecture Overview

```mermaid
flowchart LR
    Dev[Local Linux Env<br/>Makefile + Ruff + Pytest] --> Git[Git Push / PR]
    Git --> CI[CI/CD Pipeline<br/>GitHub Actions / GitLab CI / Jenkins]
    CI --> Scan[Container Build + Smoke Test<br/>Trivy Scan + CycloneDX SBOM]
    Scan --> Reg[GHCR Registry<br/>+ SLSA Build Provenance]
    Reg --> GitOps[Argo CD GitOps /<br/>OpenTofu + Helm Chart]
    GitOps --> K8s[Kubernetes Cluster<br/>Non-Root Pods + HPA + NetworkPolicy]
    K8s --> Obs[Observability Stack<br/>Prometheus + Grafana + OTel Collector]
```

## What's Inside

| Area | Files | Next-Gen DevOps Practices Covered |
| --- | --- | --- |
| **Application & Telemetry** | `app/main.py`, `app/telemetry.py`, `tests/test_app.py` | FastAPI microservice, `/healthz` & `/readyz` probes, `/metrics` Prometheus RED instrumentation, W3C `x-trace-id` propagation, structured JSON logs, optional OpenTelemetry OTLP exporter |
| **Hardened Containers** | `Dockerfile`, `.dockerignore` | Multi-stage build, non-root UID `10001`, read-only root filesystem compatible, `cap_drop: ALL`, OCI image labels, built-in `HEALTHCHECK` |
| **Local Observability Stack** | `docker-compose.yml`, `monitoring/` | Prometheus + SLO alert rules (`alerts.yml`), auto-provisioned Grafana RED dashboard, OpenTelemetry Collector |
| **Linux Automation** | `Makefile`, `scripts/setup-linux-env.sh`, `scripts/smoke-test.sh` | Idempotent Ubuntu/WSL2 workstation bootstrap, automated curl smoke verification, single-command `make ci-local` |
| **Multi-Platform CI/CD** | `.github/workflows/ci-cd.yml`, `.gitlab-ci.yml`, `Jenkinsfile` | GitHub Actions (live on push), GitLab CI, and Declarative Jenkinsfile with Trivy scanning, CycloneDX SBOMs, GHCR publish, and SLSA build provenance attestation |
| **Kubernetes, Helm & GitOps** | `charts/devops-app/`, `k8s/kind-config.yaml`, `gitops/argocd/application.yaml` | Hardened Deployment (`RuntimeDefault` seccomp, non-root, read-only FS), HPA autoscaling, Zero-Trust `NetworkPolicy`, `ServiceMonitor`, Argo CD self-healing GitOps |
| **Infrastructure as Code** | `infra/terraform/`, `modules/aws-eks/`, `modules/gcp-gke/` | OpenTofu & Terraform HCL for local `kind`, **AWS EKS** (VPC/NAT, private nodes, IRSA OIDC, add-ons), and **GCP GKE** (VPC-native, Cloud NAT, Workload Identity, Managed Prometheus) |

## What This Project Is Used For

1. **Daily DevOps Job Mirror** — Practices the exact lifecycle DevOps/SRE engineers run every day: code → lint/test → hardened Docker build → Trivy CVE/SBOM scan → SLSA-attested OCI registry → Terraform/OpenTofu cluster provisioning → Helm/Argo CD rollout → Prometheus/Grafana monitoring.
2. **Safe Hands-On Sandbox** — Break builds, trigger Prometheus alerts, test read-only container permissions, simulate Terraform drift, and practice instant `helm rollback` safely before touching production at work.
3. **Portfolio & Interview Proof** — A live public repository with green GitHub Actions runs, published GHCR container images, SLSA provenance attestations, and multi-cloud IaC (AWS EKS + GCP GKE) you can demo in interviews.
4. **Production Starter Blueprint** — Replace `app/` with any microservice (Python, Node, Go, Java) and reuse the hardened Dockerfile, Helm chart, Terraform modules, CI/CD pipelines, and observability stack as-is.

## Quickstart on Linux (Ubuntu / WSL2)

### 1. Bootstrap Your Local Linux Environment
```bash
bash scripts/setup-linux-env.sh
```

### 2. Run the Full Local CI Pipeline (Lint + Test + Hardened Docker Build + Smoke Test)
```bash
make venv
make ci-local
```

### 3. Launch the Full Observability Stack (App + Prometheus + Grafana + OTel)
```bash
make stack-up
```
- **API & Swagger Docs**: `http://localhost:8000/docs`
- **Prometheus UI & Alerts**: `http://localhost:9090`
- **Grafana Dashboard**: `http://localhost:3000` (user: `admin`, password: `devops-local-admin`)

Generate live traffic to populate the Grafana RED dashboard:
```bash
bash scripts/smoke-test.sh http://127.0.0.1:8000
```

### 4. Deploy Locally to Kubernetes (`kind` + Helm)
```bash
make k8s-up
make k8s-deploy
curl http://127.0.0.1:8080/healthz
```

### 5. Provision Cloud Kubernetes via OpenTofu / Terraform (AWS EKS or GCP GKE)

**Local `kind` cluster:**
```bash
cd infra/terraform
tofu init
tofu plan -var-file=environments/dev.tfvars
tofu apply -var-file=environments/dev.tfvars
```

**AWS EKS (VPC + Private Managed Nodes + IRSA + Helm Release):**
```bash
cd infra/terraform/cloud/aws-eks
cp terraform.tfvars.example terraform.tfvars
tofu init && tofu plan
# tofu apply   # Requires AWS credentials (aws configure / OIDC)
```

**GCP GKE (VPC-Native + Cloud NAT + Workload Identity + Managed Prometheus + Helm Release):**
```bash
cd infra/terraform/cloud/gcp-gke
cp terraform.tfvars.example terraform.tfvars   # set your GCP project_id
tofu init && tofu plan
# tofu apply   # Requires GCP credentials (gcloud auth application-default login)
```

## Daily DevOps Practice Runbook

See [`docs/DAILY_DEVOPS_RUNBOOK.md`](docs/DAILY_DEVOPS_RUNBOOK.md) for 6 real-world incident & release drills you can practice before starting your job (broken pipeline recovery, Helm atomic rollback, CrashLoopBackOff debugging, Prometheus alert firing, Terraform drift detection, and GitOps self-healing).
