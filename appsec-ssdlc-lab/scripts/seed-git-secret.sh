#!/usr/bin/env bash
# Optional: creates a file with fake secret for Gitleaks history demo
# Run once if you want gitleaks to find secrets in git history

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LAB_DIR="$(dirname "$SCRIPT_DIR")"

cd "$LAB_DIR"

if [ -d .git ]; then
  echo "Git repo exists. Current app.py already has intentional secrets."
  echo "Gitleaks will find hardcoded API_SECRET_KEY in apps/payment-api/app.py"
  exit 0
fi

echo "Initialize git repo for lab:"
echo "  cd lab && git init && git add . && git commit -m 'initial lab state'"
echo ""
echo "Secrets are already in app.py and Dockerfile for Gitleaks to detect."
