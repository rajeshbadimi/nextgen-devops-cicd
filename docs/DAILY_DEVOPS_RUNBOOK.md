# Daily DevOps Practice Runbook

Use these 6 hands-on drills to build real muscle memory for day-to-day DevOps & SRE work before your job starts.

## Drill 1: Triage a Failing CI Pipeline
1. Create a feature branch: `git checkout -b drill/ci-failure`
2. Introduce a subtle bug in `app/main.py` (for example, break the `/readyz` response key).
3. Run `make ci-local` locally, read the pytest and smoke-test failure trace, fix it, and push a PR to watch GitHub Actions run all stages.

## Drill 2: Zero-Downtime Upgrade & Instant Helm Rollback
```bash
# Deploy v1
make k8s-deploy IMAGE_TAG=v1

# Check rollout history
helm history devops-app -n devops-app

# Roll back immediately to revision 1
helm rollback devops-app 1 -n devops-app --wait
```

## Drill 3: Debug a Hardened Container (`readOnlyRootFilesystem`)
Our container runs as non-root UID `10001` with `--read-only` and `--cap-drop=ALL`.
- Practice inspecting container security posture:
  ```bash
  docker inspect devops-app --format '{{json .HostConfig.ReadonlyRootfs}} {{json .Config.User}}'
  ```
- Try writing inside the container (`docker exec devops-app touch /app/test`) to see how read-only filesystems block runtime tampering while `/tmp` remains writable via `tmpfs`.

## Drill 4: Trigger & Inspect a Prometheus Alert
1. Start the local stack with `make stack-up`.
2. Open Prometheus (`http://localhost:9090/alerts`) and confirm `DevOpsAppDown` is green.
3. Stop only the app container: `docker stop devops-app`.
4. Watch `DevOpsAppDown` transition from `Inactive` -> `Pending` -> `Firing` after 30s, then restart with `docker start devops-app`.

## Drill 5: Detect and Reconcile Terraform / OpenTofu Drift
1. Apply `infra/terraform` against your local `kind` cluster.
2. Manually edit the Kubernetes `ResourceQuota` with `kubectl edit resourcequota -n devops-app-dev`.
3. Run `tofu plan -var-file=environments/dev.tfvars` to observe infrastructure drift, then `tofu apply` to reconcile declarative state.

## Drill 6: Next-Gen Supply-Chain Verification (SBOM + SLSA)
1. After merging a PR to `main`, open the **Actions** tab on GitHub.
2. Download the `sbom-cyclonedx` artifact from the completed workflow run and inspect all OS & Python packages in `sbom.cdx.json`.
3. Verify the container's SLSA Build Provenance attestation using the GitHub CLI:
   ```bash
   gh attestation verify oci://ghcr.io/rajeshbadimi/nextgen-devops-cicd:latest --owner rajeshbadimi
   ```
