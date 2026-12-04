#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"
cd "$ROOT"
TAG="$(git rev-parse --short HEAD)-$(date +%s)"
IMAGE="${REGION}-docker.pkg.dev/${PROJECT_ID}/${AR_REPO}/api"
gcloud builds submit app --config cloudbuild.yaml --substitutions=_IMAGE="${IMAGE}",_TAG="${TAG}"
sed -i.bak "s#^  tag:.*#  tag: \"${TAG}\"#" charts/api/values.yaml && rm -f charts/api/values.yaml.bak
git add charts/api/values.yaml && git commit -m "deploy api ${TAG}" && git push
kubectl -n dev rollout status deploy/api --timeout=300s || true
kubectl -n dev get pods
