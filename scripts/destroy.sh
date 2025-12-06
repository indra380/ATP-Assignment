#!/usr/bin/env bash
set -euo pipefail

# Teardown script

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}").." && pwd)"
TF_DIR="${ROOT_DIR}/Terraform/Modules-Dev-Code-Dev"

: "${AWS_REGION:=ap-south-1}"

echo "==> Destroying infrastructure in region ${AWS_REGION}"
cd "${TF_DIR}"

if [ ! -d ".terraform" ]; then
  terraform init -upgrade
fi

terraform destroy -auto-approve -var "aws_region=${AWS_REGION}"

echo "==> Destroyed successfully!"
