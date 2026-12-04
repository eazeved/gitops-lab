#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"
if gcloud projects describe "$PROJECT_ID" >/dev/null 2>&1; then
  echo "Usando projeto existente: $PROJECT_ID"
else
  gcloud projects create "$PROJECT_ID"
fi
gcloud config set project "$PROJECT_ID"
gcloud billing projects link "$PROJECT_ID" --billing-account="$BILLING_ACCOUNT"
gcloud services enable container.googleapis.com run.googleapis.com \
  artifactregistry.googleapis.com cloudbuild.googleapis.com compute.googleapis.com \
  iam.googleapis.com secretmanager.googleapis.com monitoring.googleapis.com \
  logging.googleapis.com pubsub.googleapis.com aiplatform.googleapis.com \
  cloudresourcemanager.googleapis.com storage.googleapis.com serviceusage.googleapis.com
gsutil mb -l "$REGION" "gs://${TFSTATE_BUCKET}" || true
gsutil versioning set on "gs://${TFSTATE_BUCKET}"
gcloud auth application-default login --quiet || gcloud auth application-default login
gcloud auth application-default set-quota-project "$PROJECT_ID" || true
echo "Crie um budget alert (ex.: R\$50) em Billing > Budgets & alerts."
