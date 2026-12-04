#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"
miss=0
need() { command -v "$1" >/dev/null 2>&1 || { echo "FALTA: $1  ->  $2"; miss=1; }; }
need gcloud "https://cloud.google.com/sdk/docs/install"
need terraform "brew install terraform"
need kubectl "gcloud components install kubectl --quiet"
need helm "brew install helm"
need git "brew install git"
need jq "brew install jq"
need curl "-"
need gke-gcloud-auth-plugin "gcloud components install gke-gcloud-auth-plugin --quiet"
need infracost "brew install infracost  (ou script de instalacao oficial)"
need gh "brew install gh  (opcional: cria o repo GitOps)"
need hey "brew install hey  (carga; opcional)"
need python3 "-"
if [ "$miss" = 1 ]; then echo "Instale o que falta e rode novamente."; exit 1; fi
gcloud config set project "$PROJECT_ID" >/dev/null
infracost configure get api_key >/dev/null 2>&1 || echo "AVISO: rode 'infracost auth login' antes do passo 03."
echo "Preflight OK"
