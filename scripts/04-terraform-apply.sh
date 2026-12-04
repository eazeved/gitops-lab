#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"
cd "$TF_DIR"
[ -f tfplan.binary ] || { echo "Rode antes: 02 e 03"; exit 1; }
terraform apply tfplan.binary
rm -f tfplan.binary
gcloud container clusters get-credentials "$CLUSTER" --region "$REGION" --project "$PROJECT_ID"
kubectl get ns
