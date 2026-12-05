#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"
helm repo add kyverno https://kyverno.github.io/kyverno/ >/dev/null && helm repo update >/dev/null
helm upgrade --install kyverno kyverno/kyverno -n kyverno --create-namespace
kubectl -n kyverno rollout status deploy --timeout=300s || true
kubectl apply -f "$ROOT/policies/"
kubectl get validatingpolicies
kubectl -n dev run bad --image=nginx:latest --dry-run=server || true
kubectl get policyreport -A | head
echo "Para bloquear: troque validationActions para [Deny] em policies/*.yaml, commit e push."
