#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_DIR="$(dirname "$SCRIPT_DIR")"
CLUSTER_NAME="appsec-lab"

cd "$LAB_DIR"

echo "=== AppSec Lab Teardown ==="

read -r -p "Delete kind cluster '${CLUSTER_NAME}'? [y/N] " confirm
if [[ "$confirm" =~ ^[Yy]$ ]]; then
  kind delete cluster --name "$CLUSTER_NAME" 2>/dev/null || true
  echo "Kind cluster deleted"
fi

read -r -p "Stop DefectDojo docker compose? [y/N] " confirm2
if [[ "$confirm2" =~ ^[Yy]$ ]]; then
  docker compose down -v
  echo "DefectDojo stopped"
fi

echo "Teardown complete"
