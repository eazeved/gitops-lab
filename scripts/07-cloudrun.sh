#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"
IMAGE="${REGION}-docker.pkg.dev/${PROJECT_ID}/${AR_REPO}/api"
TAG="$(grep '^  tag:' "$ROOT/charts/api/values.yaml" | awk '{print $2}' | tr -d '"')"
cd "$TF_DIR"
terraform apply -auto-approve -var="cloudrun_image=${IMAGE}:${TAG}"
URL=$(gcloud run services describe api --region "$REGION" --format='value(status.url)')
curl -s -H "Authorization: Bearer $(gcloud auth print-identity-token)" "$URL/"; echo
echo "Apigee opcional: docs/apigee-proxy.md"
