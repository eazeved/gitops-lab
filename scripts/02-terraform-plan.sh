#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"
cd "$TF_DIR"
terraform init -backend-config="bucket=${TFSTATE_BUCKET}" -reconfigure
terraform fmt -recursive ../..
terraform validate
terraform plan -out=tfplan.binary
