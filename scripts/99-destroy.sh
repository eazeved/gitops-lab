#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"
kubectl delete application --all -n argocd --ignore-not-found || true
cd "$TF_DIR"
terraform destroy -auto-approve || true
gcloud run services delete sre-copilot --region "$REGION" --quiet || true
gcloud projects delete "$PROJECT_ID" --quiet
