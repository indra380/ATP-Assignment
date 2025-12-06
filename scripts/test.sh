#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}").." && pwd)"
TF_DIR="${ROOT_DIR}/Terraform/Modules-Dev-Code-Dev"

cd "${TF_DIR}"

if ! terraform output -raw alb_dns_name >/dev/null 2>&1; then
  echo "ALB DNS not found — deploy first!"
  exit 1
fi

ALB=$(terraform output -raw alb_dns_name)

echo "==> Testing API at http://${ALB}"

# Test /
CODE1=$(curl -s -o /tmp/root.txt -w "%{http_code}" "http://${ALB}/")
BODY1=$(cat /tmp/root.txt)

echo "GET / returned ${CODE1}"
echo "Body: ${BODY1}"

# Test /health
CODE2=$(curl -s -o /tmp/health.txt -w "%{http_code}" "http://${ALB}/health")
BODY2=$(cat /tmp/health.txt)

echo "GET /health returned ${CODE2}"
echo "Body: ${BODY2}"

if [ "$CODE1" -eq 200 ] && [ "$CODE2" -eq 200 ]; then
  echo "API is healthy!"
else
  echo "API test failed !"
  exit 1
fi
