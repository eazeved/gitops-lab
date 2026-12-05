#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"

cd "$ROOT"
mkdir -p reports
infracost scan .
infracost scan --json . > reports/cost.json
infracost inspect --top 10 || true

TOTAL=$(jq -r '.summary.total_monthly_cost // empty' reports/cost.json 2>/dev/null || true)
if [ -z "${TOTAL:-}" ]; then
  echo "AVISO: total nao encontrado no JSON. Veja a estrutura: jq 'keys' reports/cost.json"
else
  echo "Custo mensal estimado: $TOTAL USD | teto: ${COST_LIMIT_USD:-150}"
  awk -v t="$TOTAL" -v l="${COST_LIMIT_USD:-150}" 'BEGIN{exit !(t+0 > l+0)}' && {
    echo "ERRO: acima do teto."; exit 1; } || true
fi
echo "NOTA: Autopilot cobra pelos requests dos pods; some manualmente com charts/api/values.yaml."
