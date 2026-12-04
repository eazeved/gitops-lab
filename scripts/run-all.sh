#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
step() { echo; echo "=== $1 ==="; bash "$D/$1"; }
pause() { read -r -p ">> $1 [ENTER]"; }
step 00-bootstrap.sh
step 01-preflight.sh
step 02-terraform-plan.sh
step 03-cost.sh
pause "Revise reports/cost.html. Continuar com o apply?"
step 04-terraform-apply.sh
step 05-argocd.sh
step 06-build-deploy.sh
step 07-cloudrun.sh
step 08-observability.sh
step 09-policies.sh
pause "Continuar para o agente de IA?"
step 10-agent.sh
echo "Pronto. Backstage: scripts/11-backstage.md | Destruir: scripts/99-destroy.sh"
