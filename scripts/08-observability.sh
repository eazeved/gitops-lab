#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"
kubectl -n dev get podmonitoring
kubectl -n dev port-forward svc/api 8081:80 >/dev/null 2>&1 &
PF=$!; trap "kill $PF 2>/dev/null || true" EXIT; sleep 3
if command -v hey >/dev/null; then
  hey -z 60s -c 20 http://localhost:8081/work || true
  hey -z 60s -c 10 "http://localhost:8081/work?fail=50" || true
fi
echo "Metrics Explorer (PromQL): ver observability/queries.promql"
kubectl apply -f "$ROOT/observability/prometheus-frontend.yaml"
helm repo add grafana https://grafana.github.io/helm-charts >/dev/null && helm repo update >/dev/null
helm upgrade --install grafana grafana/grafana -n monitoring -f "$ROOT/observability/grafana-values.yaml"
echo "Grafana: kubectl -n monitoring port-forward svc/grafana 3000:80"
echo "Senha: kubectl -n monitoring get secret grafana -o jsonpath='{.data.admin-password}' | base64 -d"
