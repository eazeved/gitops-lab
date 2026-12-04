#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"

cd "$TF_DIR"
mkdir -p "$ROOT/reports"

# Primeira vez: infracost setup  (gera a chave gratuita)
infracost scan                                   # resumo na tela
infracost scan --json > "$ROOT/reports/cost.json"
infracost inspect --top 10 || true               # recursos mais caros

TOTAL=$(jq -r '.totalMonthlyCost // .summary.totalMonthlyCost // empty' "$ROOT/reports/cost.json" 2>/dev/null || true)
if [ -z "${TOTAL:-}" ]; then
  echo "AVISO: nao achei o total no JSON. Veja a chave certa com:"
  echo "       jq 'keys' $ROOT/reports/cost.json   |  infracost inspect --summary"
else
  echo "Custo mensal estimado: $TOTAL USD | teto: ${COST_LIMIT_USD:-150}"
  awk -v t="$TOTAL" -v l="${COST_LIMIT_USD:-150}" 'BEGIN{exit !(t+0 > l+0)}' && {
    echo "ERRO: acima do teto."; exit 1; } || true
fi
echo "NOTA: GKE Autopilot cobra pelos requests dos pods; estime manualmente com charts/api/values.yaml."

