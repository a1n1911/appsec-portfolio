#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_DIR="$(dirname "$SCRIPT_DIR")"
CLUSTER_NAME="appsec-lab"

cd "$LAB_DIR"

echo "=== AppSec Lab Setup ==="

check_cmd() {
  if ! command -v "$1" &>/dev/null; then
    echo "ERROR: $1 not found. Install: brew install $1"
    exit 1
  fi
}

for cmd in docker kubectl kind helm jq curl; do
  check_cmd "$cmd"
done

echo "[1/7] Starting DefectDojo..."
docker compose up -d
echo "Waiting for DefectDojo (up to 3 min)..."
for i in $(seq 1 36); do
  if curl -sf http://localhost:8080/login/ >/dev/null 2>&1; then
    echo "DefectDojo ready at http://localhost:8080 (admin/admin)"
    break
  fi
  sleep 5
done

echo "[2/7] Creating kind cluster..."
if kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
  echo "Cluster ${CLUSTER_NAME} already exists"
else
  kind create cluster --name "$CLUSTER_NAME" --config platform/kind/cluster.yaml
fi

echo "[3/7] Installing Vault..."
helm repo add hashicorp https://helm.releases.hashicorp.com 2>/dev/null || true
helm repo update
kubectl create namespace vault 2>/dev/null || true
helm upgrade --install vault hashicorp/vault \
  --namespace vault \
  --values platform/helm-values/vault.yaml \
  --wait --timeout 5m

echo "Waiting for Vault..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=vault -n vault --timeout=120s

echo "[4/7] Installing Kyverno..."
helm repo add kyverno https://kyverno.github.io/kyverno/ 2>/dev/null || true
helm repo update
helm upgrade --install kyverno kyverno/kyverno \
  --namespace kyverno --create-namespace \
  --values platform/helm-values/kyverno.yaml \
  --wait --timeout 5m

kubectl apply -f platform/policies/

echo "[5/7] Installing External Secrets Operator..."
helm repo add external-secrets https://charts.external-secrets.io 2>/dev/null || true
helm repo update
helm upgrade --install external-secrets external-secrets/external-secrets \
  --namespace external-secrets --create-namespace \
  --values platform/helm-values/external-secrets.yaml \
  --wait --timeout 5m

echo "[6/7] Seeding Vault secrets..."
bash scripts/seed-vault.sh

echo "[7/7] Building and loading payment-api image..."
docker build -t payment-api:lab apps/payment-api/
kind load docker-image payment-api:lab --name "$CLUSTER_NAME"

mkdir -p reports

echo ""
echo "=== Setup complete ==="
echo "DefectDojo:  http://localhost:8080 (admin/admin)"
echo "Kind cluster: $CLUSTER_NAME"
echo "Next: make scan-local  OR  push to GitLab to run CI pipeline"
