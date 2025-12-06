#!/usr/bin/env bash
set -euo pipefail

# One-click deploy script

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}").." && pwd)"
TF_DIR="${ROOT_DIR}/Terraform/Modules-Dev-Code-Dev"

# Allow override of AWS region
: "${AWS_REGION:=ap-south-1}"

echo "==> Deploying infrastructure in region: ${AWS_REGION}"
cd "${TF_DIR}"

# Initialize Terraform if first run
if [ ! -d ".terraform" ]; then
  echo "==> terraform init"
  terraform init -upgrade
fi

echo "==> terraform apply"
terraform apply -auto-approve -var "aws_region=${AWS_REGION}"

# Output ALB DNS
if terraform output -raw alb_dns_name >/dev/null 2>&1; then
  ALB=$(terraform output -raw alb_dns_name)
  echo
  echo "Deployment complete!"
  echo "API Base URL: http://${ALB}/"
  echo "Health Check: http://${ALB}/health"
else
  echo "Deployment complete, but alb_dns_name output not found."
fi
