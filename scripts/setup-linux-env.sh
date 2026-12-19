#!/usr/bin/env bash
set -euo pipefail

# Idempotent Ubuntu/Debian Linux bootstrap script for a daily DevOps workstation.
# Installs core CLI tools: git, curl, jq, make, Docker, kubectl, helm, kind, OpenTofu, and Trivy.

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "This script targets Ubuntu/Debian Linux (including WSL2)." >&2
  exit 1
fi

echo "==> Updating apt packages and installing core Linux utilities..."
sudo apt-get update -y
sudo apt-get install -y --no-install-recommends \
  ca-certificates curl gnupg lsb-release git jq make unzip python3 python3-venv python3-pip

install_if_missing() {
  local bin="$1"
  local label="$2"
  shift 2
  if command -v "$bin" >/dev/null 2>&1; then
    echo "  [ok] $label already installed: $(command -v "$bin")"
  else
    echo "  [install] Installing $label..."
    "$@"
  fi
}

install_kubectl() {
  local version
  version="$(curl -fsSL https://dl.k8s.io/release/stable.txt)"
  curl -fsSL "https://dl.k8s.io/release/${version}/bin/linux/amd64/kubectl" -o /tmp/kubectl
  sudo install -m 0755 /tmp/kubectl /usr/local/bin/kubectl
  rm -f /tmp/kubectl
}

install_helm() {
  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
}

install_kind() {
  curl -fsSL "https://kind.sigs.k8s.io/dl/v0.27.0/kind-linux-amd64" -o /tmp/kind
  sudo install -m 0755 /tmp/kind /usr/local/bin/kind
  rm -f /tmp/kind
}

install_opentofu() {
  curl -fsSL https://get.opentofu.org/install-opentofu.sh -o /tmp/install-opentofu.sh
  chmod +x /tmp/install-opentofu.sh
  sudo /tmp/install-opentofu.sh --install-method deb
  rm -f /tmp/install-opentofu.sh
}

install_trivy() {
  curl -fsSL https://raw.githubusercontent.com/aquasecurity/trivy/main/contrib/install.sh | sudo sh -s -- -b /usr/local/bin
}

install_if_missing kubectl "kubectl" install_kubectl
install_if_missing helm "Helm 3" install_helm
install_if_missing kind "kind (local Kubernetes)" install_kind
install_if_missing tofu "OpenTofu (Terraform-compatible IaC)" install_opentofu
install_if_missing trivy "Trivy (container & IaC scanner)" install_trivy

echo "==> Setup complete! Verify installed versions:"
for cmd in git docker python3 kubectl helm kind tofu trivy; do
  if command -v "$cmd" >/dev/null 2>&1; then
    printf "  %-10s : %s\n" "$cmd" "$(command -v "$cmd")"
  else
    printf "  %-10s : not installed\n" "$cmd"
  fi
done
