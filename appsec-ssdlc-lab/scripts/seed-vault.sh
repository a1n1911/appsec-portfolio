#!/usr/bin/env bash
set -euo pipefail

echo "=== Seeding Vault secrets ==="

kubectl exec -n vault vault-0 -- vault status >/dev/null 2>&1 || {
  echo "Vault pod not ready. Run make setup first."
  exit 1
}

kubectl exec -n vault vault-0 -- sh -c '
  export VAULT_ADDR=http://127.0.0.1:8200
  export VAULT_TOKEN=root

  vault secrets enable -path=secret kv-v2 2>/dev/null || true

  vault kv put secret/payment/db password="vault-secure-db-password-lab"

  vault policy write payment-api - <<EOF
path "secret/data/payment/*" {
  capabilities = ["read"]
}
EOF

  vault auth enable kubernetes 2>/dev/null || true

  vault write auth/kubernetes/config \
    kubernetes_host="https://kubernetes.default.svc:443"

  vault write auth/kubernetes/role/payment-api \
    bound_service_account_names=payment-api \
    bound_service_account_namespaces=payment-api \
    policies=payment-api \
    ttl=1h
'

echo "Vault seeded: secret/payment/db"
echo "Kubernetes auth role: payment-api"
