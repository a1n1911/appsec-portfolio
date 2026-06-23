#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_DIR="$(dirname "$SCRIPT_DIR")"
REPORTS_DIR="$LAB_DIR/reports"
DD_URL="${DEFECTDOJO_URL:-http://localhost:8080}"
DD_USER="${DEFECTDOJO_USER:-admin}"
DD_PASS="${DEFECTDOJO_PASS:-admin}"

cd "$LAB_DIR"

if [ ! -d "$REPORTS_DIR" ] || [ -z "$(ls -A "$REPORTS_DIR" 2>/dev/null)" ]; then
  echo "No reports found. Run: make scan-local"
  exit 1
fi

echo "=== DefectDojo Import ==="
echo "URL: $DD_URL"

TOKEN=$(curl -sf -X POST "$DD_URL/api/v2/token/" \
  -H "Content-Type: application/json" \
  -d "{\"username\":\"$DD_USER\",\"password\":\"$DD_PASS\"}" \
  | jq -r '.token' 2>/dev/null || echo "")

if [ -z "$TOKEN" ] || [ "$TOKEN" = "null" ]; then
  echo "WARNING: Could not get DefectDojo API token."
  echo "Import manually via UI: Engagement -> Import Scan"
  echo ""
  echo "Available reports:"
  ls -la "$REPORTS_DIR/"
  exit 0
fi

echo "API token obtained"

PRODUCT_ID=$(curl -sf "$DD_URL/api/v2/products/?name=AppSec+Lab" \
  -H "Authorization: Token $TOKEN" | jq -r '.results[0].id // empty')

if [ -z "$PRODUCT_ID" ]; then
  PRODUCT_ID=$(curl -sf -X POST "$DD_URL/api/v2/products/" \
    -H "Authorization: Token $TOKEN" \
    -H "Content-Type: application/json" \
    -d '{"name":"AppSec Lab","description":"Payment API lab course","prod_type":1}' \
    | jq -r '.id')
  echo "Created product: AppSec Lab (id=$PRODUCT_ID)"
fi

ENGAGEMENT_ID=$(curl -sf -X POST "$DD_URL/api/v2/engagements/" \
  -H "Authorization: Token $TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"name\":\"Lab Scan $(date +%Y-%m-%d)\",\"product\":$PRODUCT_ID,\"status\":\"In Progress\",\"target_start\":\"$(date +%Y-%m-%d)\",\"target_end\":\"$(date +%Y-%m-%d)\"}" \
  | jq -r '.id')
echo "Created engagement: id=$ENGAGEMENT_ID"

import_scan() {
  local file="$1"
  local scan_type="$2"
  local title="$3"
  if [ ! -f "$file" ]; then
    echo "  SKIP $title: file not found"
    return
  fi
  curl -sf -X POST "$DD_URL/api/v2/import-scan/" \
    -H "Authorization: Token $TOKEN" \
    -F "file=@$file" \
    -F "scan_type=$scan_type" \
    -F "engagement=$ENGAGEMENT_ID" \
    -F "active=true" \
    -F "verified=false" \
    -F "minimum_severity=Info" >/dev/null && echo "  OK $title" || echo "  FAIL $title"
}

import_scan "$REPORTS_DIR/semgrep.json" "Semgrep JSON Report" "Semgrep"
import_scan "$REPORTS_DIR/gitleaks.json" "Gitleaks Scan" "Gitleaks"
import_scan "$REPORTS_DIR/trivy-fs.json" "Trivy Scan" "Trivy FS"
import_scan "$REPORTS_DIR/checkov.json" "Checkov Scan" "Checkov"
import_scan "$REPORTS_DIR/trivy-image.json" "Trivy Scan" "Trivy Image"

echo ""
echo "Open DefectDojo: $DD_URL/engagement/$ENGAGEMENT_ID"
