#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_DIR="$(dirname "$SCRIPT_DIR")"
REPORTS_DIR="$LAB_DIR/reports"
DD_URL="${DEFECTDOJO_URL:-http://localhost:8080}"
DD_USER="${DEFECTDOJO_USER:-admin}"
DD_PASS="${DEFECTDOJO_PASS:-admin}"

cd "$LAB_DIR"
mkdir -p "$REPORTS_DIR"

echo "=== Local security scans ==="

echo "[1/6] Semgrep..."
semgrep scan --config p/python --config p/flask \
  --json -o "$REPORTS_DIR/semgrep.json" apps/payment-api/ 2>/dev/null || true

echo "[2/6] Gitleaks..."
gitleaks detect --source . --config .gitleaks.toml \
  --report-path "$REPORTS_DIR/gitleaks.json" --report-format json 2>/dev/null || true

echo "[3/6] Trivy filesystem (SCA)..."
trivy fs --severity HIGH,CRITICAL \
  --format json -o "$REPORTS_DIR/trivy-fs.json" apps/payment-api/ 2>/dev/null || true

echo "[4/6] Checkov..."
checkov -d iac/terraform --framework terraform \
  -o json --output-file-path "$REPORTS_DIR" 2>/dev/null || true
checkov -d iac/kubernetes --framework kubernetes \
  -o json --output-file-path "$REPORTS_DIR" 2>/dev/null || true
mv "$REPORTS_DIR/results_json.json" "$REPORTS_DIR/checkov.json" 2>/dev/null || true

echo "[5/6] Docker build + Trivy image..."
docker build -t payment-api:lab apps/payment-api/ 2>/dev/null || true
trivy image --severity HIGH,CRITICAL \
  --format json -o "$REPORTS_DIR/trivy-image.json" payment-api:lab 2>/dev/null || true

echo "[6/6] Syft SBOM..."
syft payment-api:lab -o cyclonedx-json > "$REPORTS_DIR/sbom.json" 2>/dev/null || true

echo ""
echo "=== Scan Summary ==="
for report in semgrep gitleaks trivy-fs checkov trivy-image; do
  f="$REPORTS_DIR/${report}.json"
  if [ -f "$f" ]; then
    echo "  $report: $(wc -c < "$f") bytes"
  else
    echo "  $report: not generated"
  fi
done

[ -f "$REPORTS_DIR/sbom.json" ] && echo "  sbom: $(jq '.components | length' "$REPORTS_DIR/sbom.json") components"

echo ""
echo "Reports saved to: $REPORTS_DIR/"
echo "Import to DefectDojo: make import-reports"
