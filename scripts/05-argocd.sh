#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/_common.sh"
helm repo add argo https://argoproj.github.io/argo-helm >/dev/null
helm repo update >/dev/null
helm upgrade --install argocd argo/argo-cd -n argocd --create-namespace
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s

cd "$ROOT"
sed -i.bak "s#REPO_URL#${GITOPS_URL}#g; s#PROJECT_ID#${PROJECT_ID}#g; s#REGION_PLACEHOLDER#${REGION}#g" \
  gitops/root-app.yaml gitops/apps/*.yaml charts/api/values.yaml policies/*.yaml observability/*.yaml
find . -name '*.bak' -delete
if [ ! -d .git ]; then git init -q; fi
git add -A && git commit -qm "lab: initial" || true
git branch -M main
if command -v gh >/dev/null && ! gh repo view "${GITHUB_USER}/${GITOPS_REPO}" >/dev/null 2>&1; then
  gh repo create "${GITHUB_USER}/${GITOPS_REPO}" --public --source=. --remote=origin --push
else
  git remote add origin "$GITOPS_URL" 2>/dev/null || true
  git push -u origin main
fi
kubectl apply -f gitops/root-app.yaml
echo "Senha admin ArgoCD:"; kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
echo "UI: kubectl -n argocd port-forward svc/argocd-server 8080:443  -> https://localhost:8080"
echo "Drift: kubectl -n dev scale deploy/api --replicas=5   (selfHeal reverte)"
