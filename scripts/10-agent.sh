#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"
cd "$ROOT/agent"
printf '%s' "$PERPLEXITY_API_KEY" | gcloud secrets versions add perplexity-api-key --data-file=-
python3 -m venv .venv && source .venv/bin/activate
pip install -q -r requirements.txt
echo "Teste local: export GOOGLE_CLOUD_PROJECT=$PROJECT_ID GOOGLE_CLOUD_LOCATION=global GOOGLE_GENAI_USE_VERTEXAI=true CLUSTER_NAME=$CLUSTER CLUSTER_LOCATION=$REGION PERPLEXITY_API_KEY=... ; adk web"
SA="sre-copilot@${PROJECT_ID}.iam.gserviceaccount.com"
gcloud run deploy sre-copilot --source . --region "$REGION" --no-allow-unauthenticated \
  --service-account "$SA" \
  --set-env-vars "GOOGLE_CLOUD_PROJECT=${PROJECT_ID},GOOGLE_CLOUD_LOCATION=global,GOOGLE_GENAI_USE_VERTEXAI=true,CLUSTER_NAME=${CLUSTER},CLUSTER_LOCATION=${REGION},MODEL=${GEMINI_MODEL},PPLX_MODEL=${PPLX_MODEL},REPORT_BUCKET=${PROJECT_ID}-reports" \
  --set-secrets "PERPLEXITY_API_KEY=perplexity-api-key:latest"
URL=$(gcloud run services describe sre-copilot --region "$REGION" --format='value(status.url)')
gcloud run services add-iam-policy-binding sre-copilot --region "$REGION" \
  --member="serviceAccount:pubsub-invoker@${PROJECT_ID}.iam.gserviceaccount.com" --role=roles/run.invoker
gcloud pubsub subscriptions create sre-copilot-push --topic=alerts-topic \
  --push-endpoint="${URL}/alert" \
  --push-auth-service-account="pubsub-invoker@${PROJECT_ID}.iam.gserviceaccount.com" || true
curl -s -X POST "${URL}/investigate" -H "Authorization: Bearer $(gcloud auth print-identity-token)" \
  -H 'Content-Type: application/json' -d '{"text":"Verifique o estado geral do namespace dev."}'
echo
echo "Avaliacao (interativa): python3 $ROOT/agent/eval/run_eval.py $URL"
