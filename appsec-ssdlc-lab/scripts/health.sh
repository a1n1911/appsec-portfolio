#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="appsec-lab"

echo "=== Health Check ==="

echo -n "Docker: "
docker info >/dev/null 2>&1 && echo "OK" || echo "FAIL"

echo -n "DefectDojo: "
curl -sf http://localhost:8080/login/ >/dev/null 2>&1 && echo "OK (http://localhost:8080)" || echo "FAIL"

echo -n "Kind cluster: "
kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$" && echo "OK ($CLUSTER_NAME)" || echo "FAIL"

if kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
  echo -n "Vault: "
  kubectl get pods -n vault -l app.kubernetes.io/name=vault --no-headers 2>/dev/null | grep -q Running && echo "OK" || echo "FAIL"

  echo -n "Kyverno: "
  kubectl get pods -n kyverno --no-headers 2>/dev/null | grep -q Running && echo "OK" || echo "FAIL"

  echo -n "ESO: "
  kubectl get pods -n external-secrets --no-headers 2>/dev/null | grep -q Running && echo "OK" || echo "FAIL"

  echo -n "Kyverno policies: "
  kubectl get clusterpolicy --no-headers 2>/dev/null | wc -l | xargs echo "policies"
fi

echo -n "payment-api image: "
docker image inspect payment-api:lab >/dev/null 2>&1 && echo "OK" || echo "not built (run: make build-image)"

echo -n "Reports: "
[ -d reports ] && ls reports/*.json 2>/dev/null | wc -l | xargs echo "files" || echo "none"
