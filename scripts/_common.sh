for v in PROJECT_ID REGION CLUSTER AR_REPO TFSTATE_BUCKET; do
  : "${!v:?Variavel $v vazia. Rode: source scripts/env.sh}"
done
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_DIR="$ROOT/terraform/envs/dev"
export TF_VAR_project_id="$PROJECT_ID" TF_VAR_region="$REGION"
